"""Build the patient and runner attachment kits from the shipped characters' bind meshes.

    blender -b -P tools/overhaul_basic_runner_kits.py -- --preview path/to/contact.jpg

Blender builds and exports the geometry. System Python (numpy, Pillow, scipy) bakes the
photographic surface maps and lays out the contact sheet. Source images come from the
unchanged character GLBs and the project's scan textures. Intermediate images stay outside
the project. All construction coordinates are metres in the unscaled Leo bind pose.
"""
import argparse
import io
import json
import math
import os
from pathlib import Path
import random
import re
import shutil
import struct
import subprocess
import sys
import tempfile

import numpy as np


ROOT = Path(__file__).resolve().parents[1]
MODELS = ROOT / "assets/models"
TEXTURES = ROOT / "assets/textures"
SCALES = {"patient": 1.02, "runner": 0.99}
FACE_BOTTOM, FACE_TOP = 1.875, 2.192
TAU = math.tau
# Atlas rectangles in top-left image coordinates. Each has an eight-pixel bleed.
RECT = {"face": (0, 0, 640, 672), "muscle": (640, 0, 384, 240),
        "eye": (640, 240, 192, 160), "enamel": (832, 240, 192, 160),
        "mouth": (640, 400, 240, 272), "dermis": (880,400,144,272),
        "linen": (0, 672, 384, 352),
        "hide": (384, 672, 240, 224), "label": (384, 896, 240, 128),
        "iron": (624, 672, 192, 352), "horn": (816, 672, 208, 352)}


class Glb:
    def __init__(self, path):
        data = Path(path).read_bytes()
        n, = struct.unpack_from("<I", data, 12)
        self.doc = json.loads(data[20:20+n])
        self.data = data[28+n:]

    def accessor(self, index):
        a = self.doc["accessors"][index]
        v = self.doc["bufferViews"][a["bufferView"]]
        kind = {5120: "i1", 5121: "u1", 5122: "<i2", 5123: "<u2", 5125: "<u4", 5126: "<f4"}[a["componentType"]]
        n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
        s = np.dtype(kind).itemsize
        start = a.get("byteOffset", 0) + v.get("byteOffset", 0)
        return np.ndarray((a["count"], n), dtype=kind, buffer=self.data, offset=start,
                          strides=(v.get("byteStride", n*s), s))

    def primitive(self, mesh, primitive=0):
        p = self.doc["meshes"][mesh]["primitives"][primitive]
        return ({k: self.accessor(v) for k, v in p["attributes"].items()},
                self.accessor(p["indices"]).reshape(-1, 3), p["material"])

    def image_bytes(self, index):
        v = self.doc["bufferViews"][self.doc["images"][index]["bufferView"]]
        start = v.get("byteOffset", 0)
        return self.data[start:start+v["byteLength"]]

    def bone_data(self):
        skin = self.doc["skins"][0]
        inverses = self.accessor(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
        nodes = self.doc["nodes"]
        names = [re.sub(r"_\d+$", "", nodes[i]["name"].split(":")[-1]) for i in skin["joints"]]
        return dict(zip(names, np.linalg.inv(inverses)[:, :3, 3]))


def clamp(x):
    return np.clip(x, 0., 1.)


def soft(a, b, v):
    t = clamp((v-a)/(b-a))
    return t*t*(3.-2.*t)


def blend(a, b, m):
    return a + (b-a)*np.asarray(m)[..., None]


def gauss(a):
    return np.exp(-np.minimum(20., a*a))


def face_uv(pos):
    angle = np.arctan2((pos[..., 0]-.001)/.115, (pos[..., 2]-.001)/.145)
    return np.stack((.5+angle/3.36, (FACE_TOP-pos[..., 1])/(FACE_TOP-FACE_BOTTOM)), axis=-1)


def rect_uv(slot, u, v):
    x, y, w, h = RECT[slot]
    return ((x+8+u*(w-16))/1024., 1.-(y+8+(1.-v)*(h-16))/1024.)


def raster_field(uv, indices, features, width, height):
    """Interpolate bind-space data onto UV islands, padding them through their gutters."""
    from scipy.ndimage import distance_transform_edt
    xy = uv*np.array([width, height])-.5
    out = np.zeros((height, width, features.shape[1]), np.float32)
    hit = np.zeros((height, width), bool)
    for ids in indices:
        a, b, c = xy[ids]
        left, top = np.maximum(0, np.ceil(np.minimum(np.minimum(a, b), c))).astype(int)
        right, bottom = np.minimum((width-1, height-1), np.floor(np.maximum(np.maximum(a, b), c))).astype(int)
        if left > right or top > bottom:
            continue
        ax, ay = b-a
        bx, by = c-a
        det = ax*by-ay*bx
        if abs(det) < 1.e-8:
            continue
        y, x = np.ogrid[top:bottom+1, left:right+1]
        u = ((x-a[0])*by-(y-a[1])*bx)/det
        v = (ax*(y-a[1])-ay*(x-a[0]))/det
        inside = (u >= -.00001) & (v >= -.00001) & (u+v <= 1.00001)
        iy, ix = np.nonzero(inside)
        if len(ix):
            vert, du, dv = features[ids[0]], features[ids[1]]-features[ids[0]], features[ids[2]]-features[ids[0]]
            out[iy+top, ix+left] = vert+du*u[inside, None]+dv*v[inside, None]
            hit[iy+top, ix+left] = True
    near = distance_transform_edt(~hit, return_distances=False, return_indices=True)
    return out[near[0], near[1]], hit


def sample(im, u, v):
    h, w = im.shape[:2]
    x, y = np.mod(u, 1.)*w-.5, np.mod(v, 1.)*h-.5
    ix, iy = np.floor(x).astype(int), np.floor(y).astype(int)
    return blend(blend(im[iy % h, ix % w], im[iy % h, (ix+1) % w], x-ix),
                 blend(im[(iy+1) % h, ix % w], im[(iy+1) % h, (ix+1) % w], x-ix), y-iy)


def read_image(src):
    from PIL import Image
    return np.array(Image.open(src).convert("RGB"), dtype=np.float32)


def write_image(path, pixels, quality=88):
    from PIL import Image
    image = Image.fromarray(np.uint8(np.clip(np.rint(pixels), 0, 255)))
    image.save(path, quality=quality, subsampling=0, optimize=True)


def trace(x, y, path, width):
    d = np.full(x.shape, 1., dtype=np.float32)
    for (x0, y0), (x1, y1) in zip(path, path[1:]):
        dx, dy = x1-x0, y1-y0
        t = clamp(((x-x0)*dx+(y-y0)*dy)/(dx*dx+dy*dy))
        d = np.minimum(d, (x-x0-t*dx)**2+(y-y0-t*dy)**2)
    return np.exp(-np.minimum(18., d/(width*width)))


class SkinPaint:
    def __init__(self):
        leo = Glb(MODELS / "zombie_leo.glb")
        self.native = read_image(io.BytesIO(leo.image_bytes(2)))
        self.native_normal = read_image(io.BytesIO(leo.image_bytes(1)))
        self.scan = read_image(TEXTURES / "zombie_skin_albedo.jpg")
        # Production tissue plate from polish/zombie_kits/tex/src_infected_flesh.jpg.
        self.dermis = read_image(MODELS / "zombie_runner_dermal_detail.jpg")
        self.visage = read_image(MODELS / "zombie_runner_visage_pigment.jpg")
        from scipy.ndimage import gaussian_filter
        # The undamaged crown of the original photographic head supplies fine skin grain.
        head = read_image(TEXTURES / "tactical_dermis_clean.jpg")
        self.grain = head-gaussian_filter(head, (4, 4, 0), mode="wrap")

    def pigment(self, fields, variant):
        from scipy.ndimage import gaussian_filter
        x, y, z, nx, ny, nz, u, v = fields.transpose(2, 0, 1)
        source = sample(self.native, u, v)
        angle = np.arctan2((x-.001)/.115, (z-.001)/.145)
        pu = np.where(y > 1.86, angle/TAU*2.8+.37, (x+z*.53)*1.6+.39)
        pv = -y*2.2+.21
        big = sample(self.scan, pu*.57+.17, pv*.52+.34)
        fine = sample(self.grain, pu*1.5+.18, pv*1.5+.14).mean(axis=2)
        value = source.mean(axis=2)
        color = ((value[..., None]-149.)*.42 + np.array((102., 90., 76.))
                 + (source-value[..., None])*.34 + fine[..., None]*.48)
        noise = (big[..., 0]-.55*big[..., 1]-.45*big[..., 2])/38.
        marbling = np.sin(34*x+48*y+16*z+2.1*np.sin(32*z-23*y))*.5+.5
        speckle = (big.mean(axis=2)-93.)/70.
        color = blend(color, np.array((73., 60., 69.)), clamp(.12+.23*marbling+.14*speckle))
        color += (speckle*9.)[..., None]
        head = soft(1.85, 1.94, y)
        front = soft(.06, .115, z)
        eye = np.exp(-((abs(x)-.043)/.032)**2-((y-2.039)/.020)**2)*front
        lower_eye = np.exp(-((abs(x)-.043)/.034)**2-((y-2.019)/.018)**2)*front
        temple = np.exp(-((abs(x)-.083)/.032)**2-((y-2.027)/.054)**2)*soft(-.015, .090, z)
        cheek = np.exp(-((abs(x)-.070)/.028)**2-((y-1.970)/.028)**2)*front
        brow = np.exp(-((abs(x)-.043)/.034)**2-((y-2.065)/.012)**2)*front
        zygoma = np.exp(-((abs(x)-.065)/.028)**2-((y-2.002)/.012)**2)*front
        color += ((brow+zygoma)*10.+head*4.)[..., None]
        color = blend(color, np.array((52., 42., 51.)), clamp(lower_eye*.69+temple*.33+cheek*.61))
        color = blend(color, np.array((26., 21., 25.)), eye*.91)
        veins = (np.sin(x*107.+y*83.+z*72.+3.1*np.sin(y*41.+x*22.))+
                 .53*np.sin(x*181.-y*76.+1.7*np.sin(z*114.+y*37.)))
        capillary = gauss(veins/.085)*clamp(.42+.55*marbling)*(.25+head*.38)
        color = blend(color, np.array((57., 40., 48.)), capillary*.48)
        face_cuts = [[(-.02, 2.151), (-.039, 2.138), (-.051, 2.121), (-.061, 2.114), (-.077, 2.093)],
                     [(-.05, 2.128), (-.068, 2.125), (-.078, 2.116)],
                     [(.082, 2.010), (.069, 1.990), (.072, 1.979), (.061, 1.958), (.057, 1.946)]]
        chest_cuts = [[(-.104, 1.721), (-.061, 1.684), (.003, 1.657), (.064, 1.607)],
                      [(-.082, 1.743), (-.037, 1.714), (.021, 1.688), (.091, 1.644)],
                      [(.137, 1.69), (.111, 1.622), (.087, 1.568), (.071, 1.48)]]
        wounds = np.zeros_like(x)
        coarse = np.zeros_like(x)
        warp = np.sin(y*415.+x*104.+np.sin(z*198.))*.0009
        for line in face_cuts+chest_cuts:
            is_face = line[0][1] > 1.85
            scalar = (.0030 if variant == "runner" else .0020) if is_face else .0041
            offset = -.004 if variant == "runner" and is_face else 0.
            ox = x+warp+offset
            wounds = np.maximum(wounds, trace(ox, y, line, scalar))
            coarse = np.maximum(coarse, trace(ox, y, line, scalar*3.7))
        front_side = soft(-.03, .076, z)
        wounds *= front_side
        coarse *= front_side
        finger = soft(.98, 1.16, abs(x))
        bit = np.exp(-((x+.053)/.039)**2-((y-1.955)/.030)**2)*front
        stain = clamp(coarse*(.54+.29*marbling)+finger*(.35+.46*noise)+bit*.65)
        color = blend(color, np.array((71., 32., 34.)), stain)
        color = blend(color, np.array((47., 15., 21.)), wounds*(.74+.22*marbling))
        # Broken narrow runs stay localized to the mouth, canthi, fingers, and lower rib cut.
        runs = np.zeros_like(x)
        for sx, sy, length, w in [(-.034, 2.035, .028, .0013), (.050, 2.026, .025, .0010),
                                  (-.050, 1.957, .091, .0023), (.030, 1.937, .049, .0017),
                                  (.086, 1.645, .16, .0022), (.109, 1.635, .116, .0014)]:
            t = (sy-y)/length
            line = sx+.0025*np.sin(t*4.7+sx*71.)+.003*t
            runs = np.maximum(runs, gauss((x-line)/w)*soft(-.04, .06, t)*(1.-soft(.72, 1., t)))
        color = blend(color, np.array((60., 24., 29.)), runs*front_side*.79)
        # Reproject the full-colour tissue plate in physical space, retaining its photographed
        # capillaries, flaking stratum corneum, and bruising on both sides of the UV island.
        fy = (y-1.88)/.34
        hu = angle*.285+(.57 if variant=="runner" else .43)+.045*np.sin(fy*2.)
        hv = 1.-fy*.93+.053*np.sin(angle*2.)
        uv_body_u = x*1.75+z*.83+.38
        uv_body_v = -y*1.64+z*.61+.19
        plate = blend(sample(self.dermis,uv_body_u,uv_body_v),sample(self.dermis,hu,hv),head)
        plate_gray = plate.mean(axis=2)
        grade = (plate-np.array((153.,123.,120.)))*np.array((.78,.77,.69))+np.array((88.,76.,66.))
        grade = np.clip(grade,12.,155.)
        # Preserve directional bone highlights and hollow orbital geometry in the plate.
        variation = (grade-np.array((81.,70.,62.)))*(.49+.46*head)[...,None]
        color += variation-np.array((12.,12.,11.))
        mottling=clamp((plate[...,0]-plate[...,1]-17.)/59.)
        dead=clamp((126.-plate_gray)/72.)
        fail_side=x if variant=="runner" else -x
        cheek_loss=np.exp(-((fail_side-.061)/.044)**2-((y-1.974)/.046)**2)*front_side
        temple_loss=np.exp(-((fail_side-.074)/.055)**2-((y-2.093)/.048)**2)*soft(-.04,.08,z)
        scalp=np.exp(-((y-2.146)/.041)**2-((x+(.014 if variant=="patient" else -.035))/.08)**2)
        jaw_soak=np.exp(-((x+.006)/.059)**2-((y-1.935)/.032)**2)*front
        infection=clamp(cheek_loss*.86+temple_loss*.68+scalp*.42+jaw_soak*.73)
        stained=np.array((60.,32.,32.))+(plate_gray-112.)[...,None]*.52
        color=blend(color,stained,clamp(infection*(.38+.77*mottling+.52*dead)))
        color=blend(color,np.array((39.,24.,31.)),clamp(eye*.32+temple_loss*dead*.30))
        costal_t=(1.727-y)/.234
        rib_x=.127-.071*costal_t+.013*np.sin(costal_t*3.6)
        radius=.019+.066*np.sqrt(clamp(np.sin(np.pi*clamp(costal_t))))
        rib_halo=gauss((x-rib_x)/radius)*soft(-.15,.13,costal_t)*(1.-soft(.87,1.16,costal_t))*front_side
        color=blend(color,stained,clamp(rib_halo*(.44+.43*mottling)))
        # Very fine forehead creases follow the arch of the underlying brow.
        wrinkle=np.zeros_like(y)
        for index,yy in enumerate((2.072,2.086,2.104,2.120)):
            crease=yy-.012*(x/.1)**2+.0017*np.sin(x*110.+index)+.00065*np.sin(x*264.)
            wrinkle+=gauss((y-crease)/.00092)*gauss(x/(.066+.006*index))*front_side
        color=blend(color,np.array((46.,37.,34.)),clamp(wrinkle*.50))
        fu=.5+angle/3.36
        fv=(FACE_TOP-y)/(FACE_TOP-FACE_BOTTOM)
        mirrored=variant=="runner"
        paint=sample(self.visage,1.-fu if mirrored else fu,fv)
        paint=(paint-np.array((81.,65.,60.)))*1.04+np.array((80.,69.,60.) if mirrored else (89.,74.,65.))
        face_mask=soft(1.889,1.922,y)*(1.-soft(1.34,1.66,np.abs(angle)))*(1.-soft(2.172,2.192,y))
        color=blend(color,paint,face_mask*.88)
        color=blend(color,np.array((50.,20.,24.)),clamp((wounds*.56+runs*.54)*face_mask))
        micro=(plate_gray-gaussian_filter(plate_gray,1.2))*(1.-face_mask)
        face_lum=paint.mean(axis=2)
        micro+=(face_lum-gaussian_filter(face_lum,1.3))*face_mask
        return np.clip(color,9.,173.),clamp(wounds+stain*.36+runs*.7+infection*dead*.79),fine+micro*2.-wrinkle*9.


def make_tiles(variant, work, painter, geo):
    from scipy.ndimage import gaussian_filter
    import PIL.ImageDraw
    from PIL import Image, ImageFont
    result = [np.empty((1024, 1024, 3), np.float32) for _ in range(3)]
    a, triangles, _ = geo.primitive(2)
    pos, normal, uv = a["POSITION"], a["NORMAL"], a["TEXCOORD_0"]
    high = triangles[np.min(pos[triangles, 1], axis=1) > FACE_BOTTOM-.012]
    atlas_uv = face_uv(pos)
    high = high[(np.ptp(atlas_uv[high, 0], axis=1) < .5)&
                (np.max(atlas_uv[high,0],axis=1)>0.)&(np.min(atlas_uv[high,0],axis=1)<1.)]
    fibers = read_image(TEXTURES / "tactical_cloth_disp.jpg")
    gloves = read_image(TEXTURES / "tactical_glove_albedo.jpg")
    steel = read_image(TEXTURES / "metal_tactical_albedo.jpg")
    rng = np.random.default_rng(591 if variant == "patient" else 761)
    for slot, (left, top, width, height) in RECT.items():
        w, h = width-16, height-16
        v, u = np.mgrid[0:h, 0:w].astype(np.float32)
        u, v = (u+.5)/w, (v+.5)/h
        softgrain = gaussian_filter(rng.normal(0, 1, (h, w)), 13, mode="wrap")
        softgrain /= max(1.e-5, softgrain.std())
        grain = rng.normal(0, 1, (h, w))
        weave = sample(fibers, u*1.15, v*1.35)[..., 0]
        weave = np.clip((weave-np.mean(weave))/max(np.std(weave), 1.), -3., 3.)
        rough = np.full((h, w), .58)
        ao = np.full_like(rough, .96)
        metal = np.zeros_like(rough)
        detail = np.zeros_like(rough)
        if slot == "face":
            fields, _ = raster_field(atlas_uv, high, np.column_stack((pos, normal, uv)), w, h)
            color, wet, detail = painter.pigment(fields, variant)
            detail = detail*.035+weave*.39-wet*.65
            rough = np.clip(.72-.36*wet+.026*softgrain, .26, .84)
            ao = .95-.11*wet
        elif slot == "muscle":
            strand = np.sin(u*88.+1.9*np.sin(v*7.+u*4.)+.54*softgrain)
            split = np.power(.5+.5*strand, 6)
            arbor = np.abs(np.sin(u*22.-v*5.+1.4*np.sin(v*7.))) < .065
            glisten = .5+.5*np.sin(u*19.+v*3.+softgrain*.74)
            edge = soft(.35, .0, np.minimum(u, 1.-u))
            tissue=sample(painter.dermis,u*.44+.24,v*.83+.10)
            live=tissue.mean(axis=2)-124.
            color = np.array((69., 27., 30.))+(7.*strand+2.2*grain+5.*softgrain+.46*live)[..., None]
            color = blend(color, np.array((42., 18., 22.)), clamp(split*.68+edge*.31+arbor*.41))
            color = blend(color, np.array((110., 67., 60.)), clamp(glisten**5*(1.-edge)*.35))
            rough = .205+.08*glisten
            ao = .84+.11*(1.-split)
            detail = .92*strand+.22*grain-.56*split+.02*live
        elif slot == "mouth":
            x, y = (u-.5)*2., (v-.5)*2.
            edge = clamp(np.hypot(x, y)*.95)
            pleat = np.sin(np.arctan2(y, x)*13.+3.*np.hypot(x,y)+.43*softgrain)
            color = blend(np.array((12., 7., 10.)), np.array((53., 22., 25.)), edge**2.5)
            color += (1.2*grain+pleat*edge*4.+softgrain*2.)[..., None]
            rough = .90-.52*edge**3
            ao = .33+.52*edge
            detail = .73*pleat*edge
        elif slot=="dermis":
            plate=sample(painter.dermis,u*.44+.28,v*.73+.10)
            grey=plate.mean(axis=2)-127.
            color=np.array((74.,62.,54.))+(plate-np.array((146.,119.,117.)))*.62
            rough=np.clip(.73+.004*grey,.51,.84)
            detail=(grey-gaussian_filter(grey,1.4))*.062
        elif slot == "eye":
            x, y = (u-.5)*2, (v-.5)*2
            # The actual aperture is wider than it is high. Compensate to keep the iris round.
            radius = np.hypot((x+.045)*1.92, y+.08)
            theta = np.arctan2(y+.08, (x+.045)*1.92)
            iris = 1.-soft(.48, .56, radius)
            rim = gauss((radius-.50)/.060)
            ripple = np.sin(theta*53.+1.6*np.sin(theta*19.)+radius*7.)
            lid = clamp(abs(x)**1.8*.80+abs(y)**3*.38)
            vein = gauss(np.sin(y*15.+x*4.+2.*np.sin(x*6.)+.2*softgrain)/.083)*lid
            color = blend(np.array((119., 115., 101.)), np.array((100., 57., 54.)), lid)
            color = blend(color, np.array((101., 42., 46.)), vein*.67)
            color = blend(color, np.array((95., 102., 91.))+(ripple*5.+softgrain*4.)[..., None], iris)
            color = blend(color, np.array((55., 63., 62.)), rim*.7)
            color = blend(color, np.array((70., 77., 76.)), (1.-soft(.12, .26, radius))*.74)
            color += (grain*1.1)[..., None]
            rough[:] = .18
            detail = grain*.025
        elif slot in ("enamel", "horn"):
            root = soft(.47, .98, 1.-v+.07*softgrain)
            crack = gauss(np.sin(u*37.+v*.7+softgrain*.3)/.14)*soft(.18, .87, 1.-v)
            wear = .4*grain+5.*softgrain+2.*np.sin(u*44.+v)
            tip = (128., 114., 84.) if slot == "enamel" else (75., 62., 51.)
            color = blend(np.array(tip), np.array((78., 43., 34.)), root*.87)
            color += wear[..., None]
            color = blend(color, np.array((49., 25., 24.)), crack*.62)
            rough = .22+.07*root if slot == "enamel" else .37+.17*root
            detail = .32*np.sin(u*61.+v*1.4)-.66*crack
        elif slot in ("linen", "label"):
            edge = np.minimum(u, 1.-u)
            hem = gauss((edge-.045)/.012)
            stitch = gauss((edge-.068)/.010)*soft(-.6, .3, np.cos(v*TAU*24.))
            warp = np.sin(u*w*1.15+np.sin(v*h*.43))
            weft = np.cos(v*h*.95+.4*warp)
            effusion=sample(painter.dermis,u*.88+.15,v*1.2+.13)
            dark=clamp((131.-effusion.mean(axis=2))/57.)
            seep = clamp(soft(.35, 1.5, softgrain+.59*np.sin(v*6.+u*3.)+.28*weave)*(.40+.58*dark)+dark*.38)
            linen = (108., 100., 81.) if variant == "patient" else (55., 49., 42.)
            color = np.array(linen)+(5.*weave+2.8*(warp+weft)+grain*1.8+4.*softgrain)[..., None]
            color = blend(color, np.array((65., 35., 33.)), seep*.79)
            color += (12.*stitch-7.*hem)[..., None]
            rough = np.clip(.918+weave*.010-seep*.042, .85, .96)
            detail = weave*.75+.40*(warp+weft)+hem*.9+.62*stitch
            if slot == "label":
                im = Image.fromarray(np.uint8(np.clip(color+22., 0, 255)))
                draw = PIL.ImageDraw.Draw(im)
                font = ImageFont.load_default(size=23)
                draw.text((13, 17), "WARD  4", fill=(48, 46, 41), font=font)
                draw.line((13, 48, w-13, 48), fill=(76, 71, 60), width=2)
                draw.text((13, 57), "OBS.  /  016", fill=(67, 55, 47), font=ImageFont.load_default(size=17))
                color = np.asarray(im, dtype=float)
        else:
            source = sample(gloves if slot == "hide" else steel, u*.77+.10, v*.86+.04)
            relief = source.mean(axis=2)
            relief = np.clip((relief-relief.mean())/max(1., relief.std()), -2.8, 3.)
            crease = gauss(np.sin(u*37.+v*5.+softgrain*.7)/.10)
            if slot == "hide":
                color = np.array((73., 48., 39.))+(relief*8.+grain*2.+softgrain*4.)[..., None]
                color = blend(color, np.array((46., 24., 26.)), clamp(.34+.31*softgrain))
                edge = gauss((np.minimum(u, 1.-u)-.067)/.013)
                color += (edge*(8.+11.*np.cos(v*TAU*21.)))[..., None]
                rough = np.clip(.60+relief*.045, .40, .82)
                detail = relief*.51-.8*crease+edge*.72
            else:
                rust = soft(-.14, .80, softgrain*.68+relief*.43)
                color = blend(np.array((99., 98., 89.)), np.array((80., 48., 35.)), rust)
                color += (8.*relief+3.*grain+3.*crease)[..., None]
                rough, metal = .39+.38*rust, .88-.73*rust
                detail = .43*relief+.52*rust+.11*grain
        gy, gx = np.gradient(detail)
        normals = np.stack((-gx*.34, gy*.34, np.ones_like(gx)), -1)
        normals /= np.linalg.norm(normals, axis=2)[..., None]
        maps = (color, (normals*.5+.5)*255., np.stack((ao, rough, metal), -1)*255.)
        for atlas, tile in zip(result, maps):
            atlas[top:top+height, left:left+width] = np.pad(tile, ((8, 8), (8, 8), (0, 0)), mode="edge")
    for channel, atlas in zip(("albedo", "normal", "orm"), result):
        write_image(work/f"{variant}_{channel}.jpg", atlas, 87 if channel == "albedo" else 84)


def bake_base_maps(painter, source):
    from scipy.ndimage import distance_transform_edt, gaussian_filter
    a, tri, _ = source.primitive(2)
    uv, pos, n = a["TEXCOORD_0"], a["POSITION"], a["NORMAL"]
    field, hits = raster_field(uv, tri, np.column_stack((pos, n, uv)), 1024, 1024)
    mask = distance_transform_edt(~hits) < 6.
    color, wet, fine = painter.pigment(field, "patient")
    out = read_image(io.BytesIO(source.image_bytes(1)))
    out[mask] = color[mask]
    write_image(MODELS/"zombie_runner_zh_leo_flesh_v9.jpg", out, 91)
    normal = painter.native_normal.copy()/127.5-1.
    gy, gx = np.gradient(gaussian_filter(wet*2.+fine*.06, .65))
    normal[..., 0] += gx*.65
    normal[..., 1] -= gy*.65
    normal /= np.maximum(.01, np.linalg.norm(normal, axis=2))[..., None]
    out = read_image(io.BytesIO(source.image_bytes(0)))
    out[mask] = ((normal*.5+.5)*255.)[mask]
    write_image(MODELS/"zombie_runner_zh_rotting_head_v9_normal.jpg", out, 90)
    # Tileable linen shared by the two trouser materials. Its scan, thread relief, and
    # stains wrap at both edges because the runtime repeats the fabric 2.2 times.
    source_cloth = read_image(TEXTURES/"tactical_cloth_disp.jpg")[..., 0]
    from PIL import Image
    source_cloth = np.asarray(Image.fromarray(source_cloth).resize((1024, 1024)), dtype=float)
    v, u = np.mgrid[0:1024, 0:1024]/1024.
    rng = np.random.default_rng(817)
    noise = rng.normal(0., 1., u.shape)
    broad = gaussian_filter(noise, 22., mode="wrap")
    broad /= broad.std()
    flecks = gaussian_filter(noise, 1.6, mode="wrap")
    stain = soft(.88, 1.87, broad*.74+.36*np.sin(TAU*(u*2.+v))+.9*flecks)
    fibers = np.clip((source_cloth-source_cloth.mean())/max(1., source_cloth.std()), -3., 3.)
    fabric = np.array((134., 125., 106.))+(7.*fibers+5.*broad+2.*noise)[..., None]
    fabric = blend(fabric, np.array((89., 60., 50.)), stain*.72)
    write_image(TEXTURES/"zombie_cloth_albedo.jpg", fabric, 89)

    # Tactical uses its own rig and a shader-bound dermis albedo. Its existing jaw texture,
    # dermis normal, and the parka/webbing images are individually sampled by its materials.
    tac = Glb(MODELS/"zombie_tactical.glb")
    imgs = {v["name"]: i for i, v in enumerate(tac.doc["images"])}
    for slot, mesh, pr in (("SunkenMaxilla", 0, 2), ("TornDermis", 0, 1),
                           ("WebbingbaseColorTexture", 1, 0), ("zh_tactical_suit_v10", 1, 1)):
        spec, indices, _ = tac.primitive(mesh, pr)
        xyz, tex = spec["POSITION"]*.01, spec["TEXCOORD_0"]
        # The webbing and parka are tiled authored atlases. Treat those in textile UV space.
        original = read_image(io.BytesIO(tac.image_bytes(imgs[slot])))
        h, w = original.shape[:2]
        v, u = np.mgrid[0:h, 0:w]/np.array([h, w])[:, None, None]
        if mesh == 0:
            mapping, covered = raster_field(tex, indices, np.column_stack((xyz, spec["NORMAL"])), w, h)
            x, y, z = mapping[..., 0], mapping[..., 1], mapping[..., 2]
            mark = np.zeros_like(x)
            for path in [[(-.074,.553),(-.055,.544),(-.043,.520),(-.025,.508)],
                         [(.065,.628),(.054,.606),(.062,.587),(.049,.563)],
                         [(-.023,.529),(-.034,.499),(-.037,.479),(-.045,.461)]]:
                mark = np.maximum(mark, trace(x+.0016*np.sin(y*342.+z*121.), y, path, .0038))
            mark *= soft(.008, .074, z)
            tu=.5+np.arctan2(x/.108,(z+.009)/.15)/3.36
            tv=(.762-y)/.325
            aged=sample(painter.visage,tu,tv)
            age_mask=soft(.02,.075,z)*soft(.438,.52,y)*(1.-soft(.69,.736,y))
            if slot == "SunkenMaxilla":
                edge = clamp(.48+.43*np.sin(x*103.+y*97.+2.*np.sin(x*71.)))
                pigment = soft(.598, .465, y)*soft(.003, .078, z)
                shade = blend(original, original*np.array((.76, .45, .40)), pigment*(.37+.55*edge))
                shade = blend(shade, np.array((76., 34., 31.)), mark*.73)
                patina=clamp((100.-aged.mean(axis=2))/95.)
                shade=blend(shade,shade*np.array((.88,.69,.58)),patina*age_mask*.67)
                original = np.where((distance_transform_edt(~covered)<5.)[...,None], shade, original)
                write_image(MODELS/f"zombie_tactical_{slot}.jpg", original, 91)
            normal_name = slot+"_norm"
            tangent = read_image(io.BytesIO(tac.image_bytes(imgs[normal_name])))/127.5-1.
            gy, gx = np.gradient(gaussian_filter(mark, .8))
            tangent[..., 0] += gx*2.8
            tangent[..., 1] -= gy*2.8
            relief=aged.mean(axis=2)
            micro=(gaussian_filter(relief,.65)-gaussian_filter(relief,3.8))*age_mask
            gy,gx=np.gradient(micro)
            tangent[...,0]-=gx*.028
            tangent[...,1]+=gy*.028
            tangent /= np.maximum(.01, np.linalg.norm(tangent, axis=2))[..., None]
            write_image(MODELS/f"zombie_tactical_{normal_name}.jpg", (tangent*.5+.5)*255., 90)
        else:
            dye = sample(painter.scan, u*1.4+.19, v*1.3+.28)
            rust = clamp((dye[..., 0]-.6*dye[..., 1]-.4*dye[..., 2]-4.)/33.)
            dist = np.hypot((u-.34)*1.2, (v-.28)*.89)
            rub = soft(.64, .16, dist)*(.35+.65*rust)
            albedo = blend(original, original*np.array((1.09, .66, .60)), rub*.87)
            if slot=="WebbingbaseColorTexture":
                field,_=raster_field(tex,indices,xyz,w,h)
                x,y,z=field.transpose(2,0,1)
                plate=sample(painter.dermis,x*2.3+z*.62+.4,-y*2.1+.31)
                pal=plate.mean(axis=2)
                crust=clamp((138.-pal)/71.)
                # Dye and rain carry the stain down the left collar and behind the chest buckle.
                streak=trace(x+.005*np.sin(y*76.),y,[(-.128,.43),(-.112,.36),(-.101,.27),
                                                     (-.075,.20),(-.069,.12),(-.043,.033)],.036)
                streak+=.72*trace(x,y,[(-.078,.28),(-.065,.202),(-.049,.135),(-.051,.045)],.0053)
                streak=clamp(streak*soft(-.04,.12,z)*(.36+.78*crust))
                worn=sample(painter.grain,u*3.+.13,v*3.+.19).mean(axis=2)
                albedo=albedo*(.94+.048*crust)[...,None]+(worn*.35)[...,None]
                albedo=blend(albedo,np.array((65.,42.,36.))+(pal-118.)[...,None]*.22,streak*.84)
                tan=read_image(io.BytesIO(tac.image_bytes(imgs["WebbingnormalTexture"])))/127.5-1.
                normal_stain=Image.fromarray(streak.astype(np.float32)).resize((tan.shape[1],tan.shape[0]),Image.Resampling.BILINEAR)
                gy,gx=np.gradient(gaussian_filter(np.asarray(normal_stain),.84))
                tan[...,0]+=gx*.78
                tan[...,1]-=gy*.78
                tan/=np.maximum(.01,np.linalg.norm(tan,axis=2))[...,None]
                write_image(MODELS/"zombie_tactical_WebbingnormalTexture.jpg",(tan*.5+.5)*255.,89)
            write_image(MODELS/f"zombie_tactical_{slot}.jpg", albedo, 90)
    for slot in ("CrazedLens","WinterPile"):
        original=read_image(io.BytesIO(tac.image_bytes(imgs[slot])))
        h,w=original.shape[:2]
        v,u=np.mgrid[0:h,0:w]/np.array([h,w])[:,None,None]
        sampled=sample(painter.dermis,u*.82+.08,v*.87+.10)
        stain=clamp((129.-sampled.mean(axis=2))/64.)
        if slot=="WinterPile":
            # Replace the old streaked surface with a photographed, matted canvas weave.
            warp=sample(read_image(TEXTURES/"tactical_cloth_disp.jpg"),u,v)[...,0]
            fiber=np.clip((warp-warp.mean())/max(1.,warp.std()),-3.,3.)
            dye=sample(read_image(TEXTURES/"tactical_cloth_albedo.jpg"),u,v).mean(axis=2)
            dye-=dye.mean()
            felt=gaussian_filter(np.random.default_rng(186).normal(0,1,(h,w)),12.,mode="wrap")
            felt/=max(.0001,felt.std())
            worn=np.array((81.,83.,72.))+(fiber*8.1+dye*.64+felt*4.5)[...,None]
            worn=blend(worn,np.array((62.,48.,40.))+(fiber*5.)[...,None],stain*.56)
            tan=sample(read_image(TEXTURES/"tactical_cloth_normal.jpg"),u,v)/127.5-1.
            gy,gx=np.gradient(gaussian_filter(fiber,.65))
            tan[...,0]=tan[...,0]*.68-gx*.15
            tan[...,1]=tan[...,1]*.68+gy*.15
            tan/=np.maximum(.01,np.linalg.norm(tan,axis=2))[...,None]
            write_image(MODELS/"zombie_tactical_WinterPile_norm.jpg",(tan*.5+.5)*255.,90)
        else:
            wear=gauss((v-.45-.09*np.sin(u*3.)-.044*np.sin(u*12.))/.018)
            fleck=clamp((107.-sampled.mean(axis=2))/52.)*soft(.33,.64,u)
            worn=blend(original,original*np.array((1.08,.66,.57)),clamp(fleck*.68+wear*.25))
            for path in [[(.76,.39),(.74,.36),(.731,.315),(.706,.281)],
                         [(.735,.34),(.763,.318),(.776,.29)],[(.746,.368),(.715,.366),(.691,.35)]]:
                scar=trace(u,v,path,.0012)
                worn=blend(worn,np.array((102.,96.,86.)),scar*.52)
        write_image(MODELS/f"zombie_tactical_{slot}.jpg",worn,90)


def bake_textures(work):
    work.mkdir(parents=True, exist_ok=True)
    painter = SkinPaint()
    geo = Glb(MODELS/"zombie_runner.glb")
    bake_base_maps(painter, geo)
    for variant in SCALES:
        make_tiles(variant, work, painter, geo)


class Rest:
    """The character actually loaded for either kit, with its bind skeleton in metres."""
    def __init__(self, glb):
        from mathutils.bvhtree import BVHTree
        self.geo = glb
        self.bones = {k: V(v) for k, v in glb.bone_data().items()}
        verts, faces = [], []
        for i in range(4):
            a, tri, _ = glb.primitive(i)
            faces.extend((tri+len(verts)).tolist())
            verts.extend(a["POSITION"].tolist())
        self.bvh = BVHTree.FromPolygons(verts, faces, all_triangles=True)

    def hit(self, start, direction):
        p, normal, _, _ = self.bvh.ray_cast(V(start), V(direction).normalized(), 3.)
        return p, normal

    def front(self, x, y, offset=0., back=False):
        sign = -1 if back else 1
        p, _ = self.hit((x, y, sign*.75), (0., 0., -sign))
        if p is None:
            p = self.bvh.find_nearest(V((x, y, .1*sign)))[0]
        return p+V((0., 0., offset*sign))

    def radial(self, angle, y, offset=0.):
        d = V((math.sin(angle), 0., math.cos(angle)))
        c = V((.004, y, -.014))
        # An outward ray stops on the torso before an overlapping upper arm.
        p, _ = self.hit(c, d)
        if y < 1.88:
            # Horizontal slices through a T-pose connect the shoulder to the whole arm.
            # Interpolate the two adjacent torso sections across that missing armhole.
            rx=float(np.interp(y,[1.21,1.35,1.53,1.66,1.73,1.78,1.83,1.88],
                               [.214,.198,.204,.237,.234,.207,.122,.081]))
            if p is None or (p-c).length>.34 or (y>1.68 and abs(p.x) > rx+.020):
                nearby=[]
                for direction in (-1.,1.):
                    for j in range(1,19):
                        a=angle+direction*j*.055
                        probe=V((math.sin(a),0.,math.cos(a)))
                        q,_=self.hit(c,probe)
                        if q is not None and (q-c).length<.31 and abs(q.x)<rx+.008:
                            nearby.append(((q-c).length,1./j))
                            break
                rr=sum(r*w for r,w in nearby)/sum(w for _,w in nearby) if nearby else rx
                p=c+d*min(rr,(rx+.008)/max(.02,abs(d.x)))
        elif p is None or (p-c).length>.22:
            p,_=self.hit(c+d*.20,-d)
        if p is None:
            p=self.bvh.find_nearest(c+d*.12)[0]
        return p+d*offset

    def wrist(self, side, t, angle, offset=0.):
        start, end = self.bones[side+"ForeArm"], self.bones[side+"Hand"]
        axis = (end-start).normalized()
        up = (V((0,1,0))-axis*axis.y).normalized()
        sideward = axis.cross(up)
        d = up*math.cos(angle)+sideward*math.sin(angle)
        center = start.lerp(end, t)
        hit, _ = self.hit(center+d*.17, -d)
        if hit is None:
            hit = self.bvh.find_nearest(center+d*.045)[0]
        return hit+d*offset


class Part:
    def __init__(self, name):
        self.name = name
        self.vertices, self.faces, self.uvs = [], [], []

    def add(self, verts, faces, uv):
        off = len(self.vertices)
        self.vertices.extend(verts)
        for face, coordinates in zip(faces, uv):
            self.faces.append(tuple(off+i for i in face))
            self.uvs.append(coordinates)

    def grid(self, nu, nv, fn, slot, closed=False, uvfn=None, orient=None):
        stride = nu if closed else nu+1
        verts = [V(fn(i/nu, j/nv)) for j in range(nv+1) for i in range(stride)]
        faces, uvs = [], []
        for j in range(nv):
            for i in range(nu):
                nxt = (i+1)%stride
                ids = [j*stride+i, j*stride+nxt, (j+1)*stride+nxt, (j+1)*stride+i]
                coords = [(i/nu,j/nv),((i+1)/nu,j/nv),((i+1)/nu,(j+1)/nv),(i/nu,(j+1)/nv)]
                if orient is not None:
                    n = (verts[ids[1]]-verts[ids[0]]).cross(verts[ids[3]]-verts[ids[0]])
                    if n.dot(orient) < 0:
                        ids.reverse()
                        coords.reverse()
                faces.append(ids)
                if uvfn:
                    uvs.append([rect_uv(slot, *uvfn(u, v, verts[index])) for index,(u,v) in zip(ids,coords)])
                else:
                    uvs.append([rect_uv(slot,u,v) for u,v in coords])
        self.add(verts, faces, uvs)

    def tube(self, points, widths, slot, sides=6, flat=1., hint=(0,0,1), loop=False, uvfn=None):
        points = [V(p) for p in points]
        if isinstance(widths,(float,int)):
            widths = [widths]*len(points)
        rows = []
        for j, (p, width) in enumerate(zip(points,widths)):
            prev = points[(j-1)%len(points)] if loop or j else p
            nex = points[(j+1)%len(points)] if loop or j+1<len(points) else p
            axis = (nex-prev).normalized()
            ref = V(hint)
            if abs(ref.dot(axis)) > .96:
                ref = axis.orthogonal().normalized()
            short = (ref-axis*ref.dot(axis)).normalized()
            wide = short.cross(axis).normalized()
            rows.append([p+wide*(width*math.cos(TAU*i/sides))+short*(flat*width*math.sin(TAU*i/sides)) for i in range(sides)])
        faces, uvs = [], []
        n = len(rows) if loop else len(rows)-1
        for j in range(n):
            j1 = (j+1)%len(rows)
            for i in range(sides):
                i1 = (i+1)%sides
                ids = [j*sides+i,j*sides+i1,j1*sides+i1,j1*sides+i]
                coords = [(i/sides,j/n),((i+1)/sides,j/n),((i+1)/sides,(j+1)/n),(i/sides,(j+1)/n)]
                faces.append(ids)
                uvs.append([rect_uv(slot, *(uvfn(u,v,rows[k//sides][k%sides]) if uvfn else (u,v)))
                            for k,(u,v) in zip(ids,coords)])
        if not loop:
            for j in (0,len(rows)-1):
                ids = [j*sides+i for i in (range(sides-1,-1,-1) if j == 0 else range(sides))]
                faces.append(ids)
                uvs.append([rect_uv(slot,.5+.45*math.cos(i*TAU/sides),.5+.45*math.sin(i*TAU/sides)) for i in ids])
        self.add([p for row in rows for p in row],faces,uvs)

    def finish(self, scale, material):
        mesh = bpy.data.meshes.new(self.name)
        # Character +Z faces the viewer and +Y is up. Write Blender world coordinates
        # directly so the Y-up glTF export produces identity node transforms.
        mesh.from_pydata([(v[0]*scale,-v[2]*scale,v[1]*scale) for v in self.vertices],[],self.faces)
        mesh.update()
        uv = mesh.uv_layers.new(name="Surface")
        uv.data.foreach_set("uv",np.asarray([p for row in self.uvs for p in row], np.float32).ravel())
        mesh.polygons.foreach_set("use_smooth", np.ones(len(mesh.polygons), bool))
        ob = bpy.data.objects.new(self.name, mesh)
        bpy.context.collection.objects.link(ob)
        mesh.materials.append(material)
        return ob


def fuv(_u, _v, p):
    a=math.atan2((p.x-.001)/.115,(p.z-.001)/.145)
    return max(.005,min(.995,.5+a/3.36)), max(.005,min(.995,(p.y-FACE_BOTTOM)/(FACE_TOP-FACE_BOTTOM)))


def skin_shell(rest, scale, mat):
    """Keep the source's nostrils, eyelids and lip landmarks while reducing the duplicate face."""
    a, faces, _ = rest.geo.primitive(2)
    p, n = a["POSITION"], a["NORMAL"]
    centers = p[faces].mean(1)
    angle = np.abs(np.arctan2((centers[:,0]-.001)/.115,(centers[:,2]-.001)/.145))
    keep = (centers[:,1] > 1.906-.009*np.cos(angle)) & (angle < 1.55)
    chosen = faces[keep]
    # The true body is visible at the temples, ear, and neck. Let the overlay return
    # to its photographed skin tint at the boundary, preserving the existing silhouette.
    lift = .0015+.0010*np.exp(-((abs(p[:,0])-.045)/.035)**2-((p[:,1]-2.064)/.015)**2)
    vert = p+n*lift[:,None]
    part = Part("Head__DermalRelief")
    index = {}
    points = []
    tris, uvs = [], []
    for tri in chosen:
        idx, tex = [], []
        for i in tri:
            key = tuple(np.round(p[i],5))
            if key not in index:
                index[key] = len(points)
                points.append(V(vert[i]))
            idx.append(index[key])
            tex.append(rect_uv("face",*fuv(0,0,V(p[i]))))
        if len(set(idx)) == 3:
            tris.append(idx)
            uvs.append(tex)
    part.add(points,tris,uvs)
    ob = part.finish(scale,mat)
    dec = ob.modifiers.new("Keep facial landmarks","DECIMATE")
    dec.ratio = min(1., 1940./len(tris))
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.modifier_apply(modifier=dec.name)
    return ob


def seq(n):
    return [i/(n-1) for i in range(n)]


def almond_eyes(rest, part, feral):
    for sign in (-1,1):
        center = .001+sign*.0418
        cy = 2.0397+(.0008 if sign<0 else 0.)
        width = .0198 if feral else .0183
        upper = .0098 if feral or sign<0 else .0055
        lower = .0068 if feral else .0055
        def eye(u,v):
            q = 2.*u-1.
            span = max(.055,1.-q*q)**.78
            y = cy+sign*q*.0017+span*((upper+lower)*v-lower)
            x = center+q*width
            z = rest.front(x,y).z+.0024+span*(1.-(2.*v-1.)**2)*.0034
            return V((x,y,z))
        part.grid(16,5,eye,"eye",uvfn=lambda u,v,p:(u,.5+(v-.5)*(1.-(2*u-1.)**2)**.7),
                  orient=V((0,0,1)))
        for top in (False,True):
            row = [eye(t,1. if top else 0.) for t in seq(13)]
            widths = [.0005+(.0025 if top else .0016)*math.sin(math.pi*t)**.60 for t in seq(13)]
            part.tube(row,widths,"face",5,.69,uvfn=fuv)
        # Tiny dark tear duct at the medial canthus.
        e = 0. if sign > 0 else 1.
        part.tube([eye(e,.4),eye(e+.055*sign,.43),eye(e+.09*sign,.40)],
                  [.001,.0017,.00045],"muscle",5,.68)


def tooth(part, root, tip, width, depth, rng):
    # Flattened incisors have a broad cutting edge. Canines wear to eccentric tips.
    side = rng.uniform(-.16,.16)
    axis = tip-root
    crown = rng.uniform(.43,.68)
    rows = [(0.,.77),(.27,1.),(.66,1.01),(.90,.84),(1.,crown)]
    verts = []
    for t,w in rows:
        for j in range(8):
            th = TAU*j/8
            c,s = math.cos(th),math.sin(th)
            x = math.copysign(abs(c)**.66,c)*width*w
            z = math.copysign(abs(s)**.75,s)*depth*w
            verts.append(root+axis*t+V((x+width*side*t,z*.10+width*.12*c*t,z)))
    faces, uv = [], []
    for j in range(len(rows)-1):
        for i in range(8):
            k=(i+1)%8
            faces.append((j*8+i,j*8+k,(j+1)*8+k,(j+1)*8+i))
            uv.append([rect_uv("enamel",u,v) for u,v in
                       ((i/8,1.-rows[j][0]),((i+1)/8,1.-rows[j][0]),((i+1)/8,1.-rows[j+1][0]),(i/8,1.-rows[j+1][0]))])
    # The root is buried in the gingiva. The tip closes with a small worn facet.
    faces.append(tuple(range(32,40)))
    uv.append([rect_uv("enamel",.5+.25*math.cos(i*TAU/8),.08+.055*math.sin(i*TAU/8)) for i in range(8)])
    if axis.y > 0:
        faces = [tuple(reversed(f)) for f in faces]
        uv = [list(reversed(us)) for us in uv]
    part.add(verts,faces,uv)


def jaw(rest, part, feral, rng):
    width = .061 if feral else .047
    drop = .094 if feral else .043
    cx = .002 if feral else -.008
    def line(q):
        w = max(.008,1.-q*q)**.67
        x = cx+q*(width+(.009 if q < 0 else .002))
        mid = 1.948+(.001 if feral else -.012)*q+(.003*math.sin(q*3.6) if not feral else 0.)
        top = mid+(.017 if feral else .009)*w-.0018*math.cos(q*8.)
        low = mid-drop*w+.0020*math.sin(q*8.+.4)
        return x,top,low
    def point(q,t):
        x,top,low = line(q)
        y = low+(top-low)*t
        seed = rest.front(x,y).z
        if feral and y<1.912:
            seed = max(seed,.145-abs(q)**1.6*.043-(1.912-y)*.18)
        rim = (abs(2*t-1.)**3)*.009+(abs(q)**3)*.003
        return V((x,y,seed+.0049+rim))
    part.grid(32,11,lambda u,v:point(2*u-1,v),"mouth",orient=V((0,0,1)))
    throat_faces=len(part.faces)
    for top in (False,True):
        step = seq(29)
        coords = [point(2*t-1,1. if top else 0.) for t in step]
        widths = [.0013+(.0040 if top else .0058)*math.sin(math.pi*t)**.58*
                  (1.+.24*math.sin(t*41.)) for t in step]
        part.tube(coords,widths,"muscle",7,.58)
    # Skin rolls away from the torn vermilion edge into the cheek and philtrum.
    # Its outer row is seated in the same sampled dermis as the rest of the face.
    def upper_flap(u,v):
        q=2.*u-1.
        p=point(q,1.)
        x=p.x+q*v*(.010+.007*max(0.,-q))
        y=p.y+v*(.0038+.009*abs(q)+.009*max(0.,-q)**2)
        base=rest.front(x,y).z
        zz=p.z+(base+.002-p.z)*v+.0017*math.sin(v*math.pi)*(1.+.4*math.sin(u*38.))
        return V((x,y,zz))
    part.grid(28,5,upper_flap,"face",uvfn=fuv,orient=V((0,0,1)))
    # The v-shaped submental pad wraps back under the original chin, closing the silhouette.
    def underside(u,v):
        q = u*2-1
        start = point(q,0.)
        w = max(.002,1.-q*q)**.67
        lip = .020 if feral else .012
        y = start.y-lip*math.sin(v*math.pi*.83)*w
        forward = start.z+(.004*math.sin(v*math.pi)-(.033 if feral else .016)*v*v)*w
        if v>.70:
            forward = (1.-(v-.70)/.30)*forward+((v-.70)/.30)*min(forward,rest.front(start.x,y).z+.0005)
        return V((start.x,y,forward))
    part.grid(25,5,underside,"face",uvfn=lambda u,v,p:fuv(u,v,V((p.x,1.915-.012*v+.002*abs(2*u-1),p.z))),
              orient=V((0,-.8,.45)))
    for upper, qs in ((True,[-.86,-.67,-.47,-.28,-.095,.105,.285,.48,.685,.865]),
                      (False,[-.79,-.62,-.43,-.235,-.035,.17,.36,.57,.77])):
        for j,q in enumerate(qs):
            if (not feral and ((upper and j == 2) or (not upper and j in (2,7)))) or (feral and not upper and j==5):
                continue
            t = 1. if upper else 0.
            root = point(q,t)+V((0,0,.0018))
            length = (.0108+.0045*(.4+.6*abs(q))+.0045*(j in (1,8)))*(1.14 if feral else .92)
            if (j+int(upper))%7 == 0:
                length *= .56
            dy = -length if upper else length
            tip = root+V((rng.uniform(-.002,.002)-q*.0023,dy,.0026))
            tooth(part,root,tip,(.00465 if not feral else .0056)*rng.uniform(.84,1.10),.0031,rng)
    # A partly visible asymmetric tongue rises from the floor, with a shallow central sulcus.
    def tongue(u,v):
        q = (u-.5)*1.06+.085
        span = max(.015,1.-((u-.5)*2)**2)
        p = point(q,.095+span*(.07+.23*v))
        p.z += (.006+.009*span*math.sin(v*math.pi)-.0020*math.exp(-((u-.50)/.055)**2))
        return p
    part.grid(15,5,tongue,"muscle",orient=V((0,0,1)))
    # Glimpse the forked soft-palate arch and the narrow rim of the pharyngeal recess.
    for sign in (-1,1):
        coords=[(.09,.89),(.21,.86),(.33,.80),(.43,.70),(.48,.53),(.56,.40)]
        row=[point(q*sign,t)+V((0,0,.0027)) for q,t in coords]
        part.tube(row,[.0012,.0017,.0022,.0024,.0020,.0007],"mouth",5,.63)
    root=point(.045,.89)
    tip=point(.049,.71)
    part.tube([root,root.lerp(tip,.6)+V((0,0,.003)),tip+V((0,0,.003))],
              [.0025,.0020,.0007],"mouth",5,.65)
    # Torn buccinator fans are fleshy at their anchors and thin between the arches.
    for sign in (-1,1):
        count = 4 if (feral or sign < 0) else 1
        for k in range(count):
            q = sign*(.61+.067*k)
            p0 = point(q,1.)
            p1 = point(sign*min(.99,abs(q)+.045),0.)
            start = rest.front(p0.x+sign*(.013+.003*k),p0.y+.010+.005*k,.002)
            pts = []
            for t in seq(7):
                p = start.lerp(p1,t)
                mid = rest.front(p.x,p.y).z
                p.z = max(p.z,mid+.0035)+.0032*math.sin(t*math.pi)
                p.x += .0025*math.sin(t*math.pi)*sign
                pts.append(p)
            part.tube(pts,[(.0013+.00040*(k%3))*(.59+2.1*abs(2*t-1.)**1.65) for t in seq(7)],
                      "muscle",5,.58)
        def cheek_flap(u,v):
            q=sign*(.69+.30*u)
            p=point(q,v)
            x=p.x+sign*(.011+.021*abs(v-.5))*(1.-u)
            y=p.y+.012*v*(1.-u)+.0015*math.sin(u*12.)
            damp=(1.-u)*(.25+.75*abs(2.*v-1.))
            z=p.z+(rest.front(x,y).z+.0024-p.z)*damp+.0016*math.sin(v*math.pi)
            return V((x,y,z))
        part.grid(7,9,cheek_flap,"face",uvfn=fuv,orient=V((0,0,1)))
    return throat_faces


def surface_sliver(rest, part, path, widths, slot="muscle", back=False, lift=.003, sides=6):
    points = [rest.front(x,y,lift,back) for x,y in path]
    part.tube(points,widths,slot,sides,.53,hint=(0,0,-1 if back else 1),
              uvfn=fuv if slot=="face" else None)


def scalp_and_scars(rest, part, feral, rng):
    for k in range(25 if feral else 31):
        sign = -1 if rng.random()<.69 else 1
        a = sign*rng.uniform(.87,2.69)
        root_y = rng.uniform(2.091,2.157)
        length = rng.uniform(.026,.075)
        points=[] 
        for t in seq(6):
            theta = a+sign*(.19*t+.054*math.sin(t*4.+k))
            p = rest.radial(theta,root_y-length*t,.0015+.0025*(t**3))
            points.append(p)
        part.tube(points,[.0011,.00155,.0014,.0011,.00075,.00018],"hide",3,.41)
    line = [(-.024,2.150),(-.033,2.144),(-.043,2.135),(-.050,2.120),(-.062,2.114),(-.071,2.101)]
    surface_sliver(rest,part,line,[.0003,.0008,.0014,.0012,.00095,.00025],"face",lift=.0022)
    for sign in (-1,1):
        line = [(sign*.079,2.009),(sign*.072,2.006),(sign*.060,2.001),(sign*.053,1.997)]
        surface_sliver(rest,part,line,[.00045,.0026,.0020,.00032],"face",lift=.0031)
        # Furrowed supraorbital ridges extend into the upper eyelid without covering the iris.
        def brow(u,v):
            x=sign*(.015+.069*u)
            y=2.048+.014*v+.0095*math.sin(u*math.pi)+(.0025 if feral else .004)*(1.-u)
            rise=.0023+.0042*math.sin(v*math.pi)*math.sin(u*math.pi)
            return rest.front(x,y,rise)
        part.grid(11,4,brow,"face",uvfn=fuv,orient=V((0,0,1)))


def neck_cords(rest, part, feral):
    for sign in (-1,1):
        for j in range(2 if feral else 1):
            s = .006*j
            path = [(sign*(.076-s),1.945),(sign*(.070-s),1.914),(sign*(.062-s),1.885),
                    (sign*(.046-s),1.855),(sign*(.030-s),1.834),(sign*(.022-s),1.824)]
            surface_sliver(rest,part,path,[.0004,.0048,.0071 if feral else .0057,.0045,.0030,.0004],
                           "dermis",lift=.0011)
            if j==0 and (feral or sign<0):
                surface_sliver(rest,part,path[1:5],[.0005,.0015,.0018,.0003],"muscle",lift=.004)


def thorax(rest, part, feral):
    def site(t):
        return (.127-.071*t+.013*math.sin(t*3.6),1.727-.234*t)
    def half(t):
        return (.049 if not feral else .038)*max(.006,math.sin(math.pi*t))**.68*(1.+.19*math.sin(29*t+.6))
    def bed(u,t):
        x,y=site(t)
        s=(2*u-1.)*half(t)
        y+=s*.39
        x+=s
        return rest.front(x,y,.0026+.0053*(abs(2*u-1)**2)*math.sin(math.pi*t))
    part.grid(11,24,bed,"muscle",orient=V((0,0,1)))
    for side in (0,1):
        tvals=seq(24)
        points=[bed(side,t) for t in tvals]
        widths=[.0006+.0045*math.sin(math.pi*t)**.77*(1.+.36*math.sin(36*t+side)) for t in tvals]
        part.tube(points,widths,"muscle",5,.66)
    for j,t in enumerate((.22,.375,.53,.685,.79)):
        pts=[]
        for k in seq(8):
            p=bed(.06+.86*k,t+.050*k+.019*math.sin(k*math.pi))
            p.z+=.001+.006*math.sin(k*math.pi)
            pts.append(p)
        widths=[(.0011+.0037*math.sin(math.pi*t)**.45)*(1.0 if j!=4 else .7) for t in seq(8)]
        part.tube(pts,widths,"enamel" if j in (1,2,3) else "muscle",6,.63)
    for k in range(5):
        start=.05+.14*k
        ts=seq(7)
        pts=[bed(.09+.07*math.sin(t*4.+k),start+.17*t) for t in ts]
        part.tube(pts,[.00055+.0018*math.sin(t*math.pi) for t in ts],"muscle",5,.7)
    for k in range(3 if feral else 2):
        path=[(-.166+.014*k,1.724+.011*k),(-.123+.012*k,1.711+.013*k),(-.069+.011*k,1.68+.016*k),
              (-.035+.012*k,1.661+.018*k),(.008+.014*k,1.644+.019*k)]
        surface_sliver(rest,part,path,[.0004,.0018,.0026,.0015,.0004],lift=.0019,sides=5)


def draped_torso(rest, lower, upper, feral):
    # Incomplete angular panels leave an irregular open seam around the exposed ribs/back.
    panels = [(-2.90,-.12,1.313,1.795),(.82,2.86,1.327,1.690)] if feral else [
        (-3.03,-.16,1.325,1.784),(.91,3.21,1.360,1.722)]
    for k,(start,end,base,top) in enumerate(panels):
        def drape(u,v):
            a = start+(end-start)*u+.021*math.sin(v*12.+k)+.09*(v-.5)
            hem = base+.035*math.sin(a*3.4)+.017*math.sin(a*12.+k)-.044*max(0.,math.cos(a*12.2))**6
            collar = top-.088*(u-.43)**2+.034*math.cos(a*2.3)+.012*math.sin(a*7.)
            if feral:
                collar -= .065*math.sin(u*3.+.5)**2
                hem += .051
            y = hem+(collar-hem)*v
            fold = (.0048+.0029*math.sin(a*24.+v*4.+1.3*math.sin(v*7.))+
                    .0045*(1.-v)**2*(.5+.5*math.sin(a*14.)))
            return rest.radial(a,y,fold+.0022)
        for part,start_v,end_v in ((lower,0.,.505),(upper,.477,1.)):
            part.grid(26,6,lambda u,v:drape(u,start_v+(end_v-start_v)*v),"linen",
                      uvfn=lambda u,v,p:(u,start_v+(end_v-start_v)*v))
        # Individually split warp bundles stay attached to actual hem vertices.
        for index in (4,9,14,19,23):
            u=index/25
            root=drape(u,0.)
            for j in (0,1):
                prev=drape(u+(j-.5)*.01,.022)
                tip=root+V((.004*math.sin(index+j),-.012-.011*math.cos(index)**2-j*.004,.003*math.cos(index)))
                lower.tube([prev,root,tip], [.00105,.0011,.0002],"linen",3,.5)


def torso_band(rest, part, h, tilt, width, slot, phase=0.):
    def wrap(u,v):
        a=TAU*u
        y=h+tilt*math.sin(a+.21)+.012*math.sin(a*2.+phase)+(v-.5)*width*(1.+.08*math.sin(a*9.))
        return rest.radial(a,y,.0096+.0025*math.sin(v*math.pi))
    part.grid(48,3,wrap,slot,closed=True,uvfn=lambda u,v,p:(v,u))
    return wrap


def d_ring(part, center, across, down, w=.030, length=.031, thickness=.0026):
    across, down = across.normalized(),down.normalized()
    local=[(-.50,0.),(-.27,0.),(.22,0.),(.48,.04),(.51,.24),(.47,.53),(.34,.80),
           (.15,.94),(-.10,.98),(-.34,.84),(-.46,.63),(-.51,.35),(-.51,.12)]
    points=[center+across*(u*w)+down*(v*length) for u,v in local]
    part.tube(points,thickness,"iron",6,loop=True)


def patient_harness(rest, chest, belly):
    upper=torso_band(rest,chest,1.666,.084,.042,"linen")
    lower=torso_band(rest,belly,1.443,-.054,.040,"hide",1.)
    for part,band,u in ((chest,upper,.885),(belly,lower,.095),(belly,lower,.82)):
        p=band(u,.22)
        tangent=(band(u+.002,.22)-band(u-.002,.22)).normalized()
        normal=V((math.sin(u*TAU),0,math.cos(u*TAU)))
        top=p+normal*.0023
        d_ring(part,top,tangent,V((0,-1,0)),w=.039,length=.032)
        # Folded keeper stitched into the strap captures the straight side of the D.
        def keeper(s,t):
            return top+tangent*((s-.5)*.018)+V((0,.029*t-.003,0))+normal*(.001+.0018*math.sin(t*math.pi))
        part.grid(3,4,keeper,"hide",orient=normal)
    def badge(u,v):
        x=-.177+u*.077
        y=1.700+.028*v+.011*u
        return rest.front(x,y,.013+.001*math.sin(u*6.))
    chest.grid(6,3,badge,"label",orient=V((0,0,1)))
    # A loose cuff strap hangs from the lower ring before bending back against the hip.
    def tail(u,v):
        a=.58+.105*v+(u-.5)*.112*(1.-.43*v)
        y=1.422-.159*v+.007*math.sin(u*9.)*v**4
        return rest.radial(a,y,.010+.014*math.sin(v*math.pi)+.006*v)
    belly.grid(5,10,tail,"linen")


def runner_back(rest, part, low, hips):
    for sign in (-1,1):
        def blade(u,v):
            # The scapular spine is broad at its lateral root and folds down to its inferior angle.
            width=.016+.071*math.sin(math.pi*v)**.66
            x=sign*(.073+.089*v+(u-.5)*width)
            y=1.614+.144*v+.024*(u-.5)
            ridge=math.sin(u*math.pi)**.82*math.sin(math.pi*v)**.62
            return rest.front(x,y,.001+.0145*ridge,True)
        part.grid(7,12,blade,"dermis",orient=V((0,0,-1)))
        for k in range(2):
            s=.014*k
            path=[(sign*(.188-s),1.750-.004*k),(sign*(.167-s),1.721),(sign*(.135-s),1.687),
                  (sign*(.095-s),1.66),(sign*(.058-s),1.626)]
            surface_sliver(rest,part,path,[.0007,.0042,.0068,.0041,.0007],
                           "muscle" if k==0 else "dermis",True,lift=.007,sides=6)
    for i in range(10):
        y=1.769-i*.041
        owner=part if y>=1.61 else low
        size=.014+math.sin(i*.31)*.005
        for sign in (-1,1):
            path=[(sign*.003,y-.012),(sign*.008,y-.002),(sign*size,y+.009),
                  (sign*(size+.005),y+.012)]
            surface_sliver(rest,owner,path,[.0025,.0067,.0045,.0007],"enamel" if i in (2,3,6) else "dermis",
                           True,lift=.0047,sides=6)
        if i<9:
            surface_sliver(rest,owner,[(.0,y-.008),(.001,y-.022),(.0,y-.034)],
                           [.0031,.0046,.0020],"dermis",True,lift=.0054,sides=5)
    for k in range(2):
        path=[(-.15,1.67+.026*k),(-.09,1.626+.027*k),(-.022,1.59+.025*k),(.045,1.547+.031*k)]
        surface_sliver(rest,low,path,[.0005,.0025,.0021,.0004],"muscle",True,lift=.0036,sides=5)
    def pelvic(u,v):
        a=-1.02+.82*u+.43*v
        y=1.27+.108*v+.017*math.sin(u*8.)-.053*(1-v)**3*math.sin(u*5.4)**2
        return rest.radial(a,y,.005+.003*math.sin(u*18.+v*2.))
    hips.grid(9,5,pelvic,"linen")


def wrist_bindings(rest, part, side, feral):
    if feral:
        # Helical bandages have distinct torn ends and irregular widths, following the forearm.
        def gauze(u,v):
            a=TAU*u*2.65+(.4 if side == "Left" else 1.3)
            t=.43+.46*u+(v-.5)*(.087+.024*math.sin(u*21.))
            return rest.wrist(side,t,a,.0027+.0018*math.sin(v*math.pi))
        part.grid(45,3,gauze,"linen",uvfn=lambda u,v,p:(v,u))
        angles=[TAU*t*1.35+.8 for t in seq(31)]
        wire=[rest.wrist(side,.49+.36*t,a,.0052) for t,a in zip(seq(31),angles)]
        part.tube(wire,.00135,"iron",5)
        for j in (6,15,23):
            p=wire[j]
            d=(p-rest.bones[side+"ForeArm"].lerp(rest.bones[side+"Hand"],.49+.36*j/30)).normalized()
            tangent=(wire[j+1]-wire[j-1]).normalized()
            part.tube([p-tangent*.005,p+d*.0015,p+d*.006+tangent*.003],
                      [.0011,.0015,.00022],"iron",4)
        for k in (0,1):
            pts=[gauze(.96+.035*t,.1+.5*k)-V((.002*t,.015*t*t,0)) for t in seq(4)]
            part.tube(pts,[.0015,.0013,.0008,.00022],"linen",3,.45)
    else:
        def cuff(u,v):
            return rest.wrist(side,.80+(v-.5)*.199,TAU*u,.0034+.002*math.sin(v*math.pi))
        part.grid(27,4,cuff,"hide",closed=True,uvfn=lambda u,v,p:(v,u))
        for v in (.04,.95):
            pts=[cuff(k/25,v) for k in range(25)]
            part.tube(pts,.00155,"linen",4,loop=True)
    # A keeper tab passes through the first link. The last link has a visible break.
    frac=.775 if not feral else .735
    angle=2.80 if side=="Left" else 3.32
    cent=rest.wrist(side,frac,angle,.0048)
    along=(rest.bones[side+"Hand"]-rest.bones[side+"ForeArm"]).normalized()
    down=V((0,-1,0))
    d_ring(part,cent,along,down,.020,.020,.0022)
    if not feral:
        count=2 if side=="Left" else 1
        for i in range(count):
            anchor=cent+down*(.021+i*.019)
            across=V((0,0,1)) if i%2==0 else along
            points=[anchor+across*(.007*math.cos(TAU*t))+down*(.012*math.sin(TAU*t)+.005)
                    for t in ([j/14 for j in range(14)] if i+1<count else [.02+.83*j/13 for j in range(14)])]
            part.tube(points,.00215,"iron",5,loop=i+1<count)


def claws(rest, parts, side, feral):
    palm=Part(side+"Hand__ExtensorTendons")
    parts.append(palm)
    joints=rest.bones
    geo,_,_=rest.geo.primitive(2)
    positions=geo["POSITION"]
    verts=geo["JOINTS_0"][np.arange(len(positions)),np.argmax(geo["WEIGHTS_0"],axis=1)]
    joints_raw=rest.geo.doc["skins"][0]["joints"]
    source_names=[re.sub(r"_\d+$","",rest.geo.doc["nodes"][j]["name"].split(":")[-1]) for j in joints_raw]
    def dorsal(p):
        hit,_=rest.hit(p+V((0,.085,0)),(0,-1,0))
        return hit if hit is not None else p
    for index,finger in enumerate(("Index","Middle","Ring","Pinky","Thumb")):
        key=side+"Hand"+finger
        knuckle,j2,j3=(joints[key+str(i)] for i in (1,2,3))
        axis=(j3-j2).normalized()
        source=positions[verts == source_names.index(key+"3")]
        dist=(source-np.array(j3))@np.array(axis)
        nail_end=V(source[np.argmax(dist)])
        b=Part(key+"3__SplitNail")
        parts.append(b)
        raw_end=dorsal(nail_end-axis*.003)
        base=dorsal(raw_end-axis*.013)
        reach=(.025+.011*math.sin((index+.5)*1.5)**2) if feral else .006+.004*(index%2)
        normal=(V((0.,1.,0.))-axis*axis.y).normalized()
        across=normal.cross(axis).normalized()
        if finger=="Thumb":
            reach*=.68
        def nail(u,v):
            arch=math.sin(v*math.pi)
            center=base.lerp(raw_end,min(1.,v/.38))
            ext=max(0.,(v-.38)/.62)
            center+=axis*(reach*ext)-normal*((.47 if feral else .30)*reach*ext*ext)
            taper=(1.-.98*ext**1.22)
            w=(.0077 if finger not in ("Pinky","Thumb") else .0064)*(1.+.12*arch)*taper
            h=(.0038 if feral else .0023)*(.53+.47*arch)*taper
            return center+across*(w*math.cos(u*TAU)+reach*.08*ext*ext)+normal*(.0009+h*math.sin(u*TAU))
        b.grid(8,7,nail,"horn",closed=True,uvfn=lambda u,v,p:(u,1.-v))
        for ring in (0,7):
            order=list(range(8)) if ring else list(reversed(range(8)))
            b.faces.append(tuple(ring*8+i for i in order))
            b.uvs.append([rect_uv("horn",.5+.08*math.cos(i*TAU/8),
                                  (.09 if ring else .87)+.04*math.sin(i*TAU/8)) for i in order])
        for q in (0.,.50):
            points=[nail(q,t*.62) for t in seq(5)]
            b.tube(points,[.00065,.0010,.00085,.00057,.00018],"muscle",3,.53)
        proximal=joints[side+"Hand"].lerp(knuckle,.32)
        row=[dorsal(proximal.lerp(knuckle,t))+normal*.001 for t in seq(6)]
        palm.tube(row,[.00045,.0013,.0022,.0025,.0029,.0006],"muscle" if feral else "hide",5,.51,hint=normal)


def assemble(variant, rest, work):
    from zombie_kit_lib import final_material, export_glb
    scale=SCALES[variant]
    mat=final_material("QuarantineDermis" if variant=="patient" else "PursuitDermis",
                       *(str(work/f"{variant}_{channel}.jpg") for channel in ("albedo","normal","orm")))
    feral=variant=="runner"
    parts=[]
    def new(name):
        p=Part(name)
        parts.append(p)
        return p
    rng=random.Random(154 if feral else 129)
    objects=[skin_shell(rest,scale,mat)]
    almond_eyes(rest,new("Head__CorneasAndLids"),feral)
    mandible=new("Head__AvulsedMandible" if feral else "Head__TornBuccalArch")
    throat_faces=jaw(rest,mandible,feral,rng)
    scalp_and_scars(rest,new("Head__ScalpAndTemples"),feral,rng)
    neck_cords(rest,new("Neck__CervicalTendons"),feral)
    thorax(rest,new("Spine2__CostalWound"),feral)
    draped_torso(rest,new("Spine1__TornCanvas"),new("Spine2__ShoulderCanvas"),feral)
    if feral:
        runner_back(rest,new("Spine2__ScapularRidge"),new("Spine1__LumbarRidge"),new("Hips__GauzeTail"))
    else:
        patient_harness(rest,new("Spine2__RestraintYoke"),new("Spine1__WaistRestraint"))
    for side in ("Left","Right"):
        wrist_bindings(rest,new(side+"ForeArm__Shackle" if feral else side+"ForeArm__BrokenCuff"),side,feral)
        claws(rest,parts,side,feral)
    objects.extend(p.finish(scale,mat) for p in parts)
    # The recess receives indirect light. A low dielectric response prevents a broad
    # studio panel or the player's beam from turning the back of the throat into grey plastic.
    throat=mat.copy()
    throat.name=mat.name+"OralRecess"
    shader=next(n for n in throat.node_tree.nodes if n.type=="BSDF_PRINCIPLED")
    shader.inputs["IOR"].default_value=1.10
    shader.inputs["Specular IOR Level"].default_value=.08
    mouth_ob=next(ob for ob in objects if ob.name==mandible.name)
    mouth_ob.data.materials.append(throat)
    for p in mouth_ob.data.polygons[:throat_faces]:
        p.material_index=1
    def count(ob):
        return sum(len(p.vertices)-2 for p in ob.data.polygons)
    total=sum(count(ob) for ob in objects)
    if total>11700:
        reduced=[ob for ob in objects if count(ob)>240 and "DermalRelief" not in ob.name]
        adjustable=sum(count(ob) for ob in reduced)
        ratio=(11610-total+adjustable)/adjustable
        for ob in reduced:
            mod=ob.modifiers.new("Preserve silhouette budget","DECIMATE")
            mod.ratio=max(.15,min(1.,ratio))
            bpy.context.view_layer.objects.active=ob
            bpy.ops.object.modifier_apply(modifier=mod.name)
    out=MODELS/f"zombie_kit_{variant}.glb"
    triangulate_and_repair(objects)
    export_glb(str(out),objects,jpeg_q=87)
    return out


def triangulate_and_repair(objects):
    import bmesh
    borders=[((x+5)/1024.,(x+w-5)/1024.,1.-(y+h-5)/1024.,1.-(y+5)/1024.)
             for x,y,w,h in RECT.values()]
    for ob in objects:
        bm=bmesh.new()
        bm.from_mesh(ob.data)
        bmesh.ops.triangulate(bm,faces=list(bm.faces))
        bmesh.ops.dissolve_degenerate(bm,dist=1.e-8,edges=list(bm.edges))
        uv=bm.loops.layers.uv.active
        # Tiny cut ends on projected skin can be edge-on in the facial UV projection.
        # Give those triangles their own two-texel footprint in the same patch.
        for face in bm.faces:
            points=[loop[uv].uv.copy() for loop in face.loops]
            if not any(all(x0<=p.x<=x1 and y0<=p.y<=y1 for p in points) for x0,x1,y0,y1 in borders):
                def distance(rect):
                    x0,x1,y0,y1=rect
                    return sum((p.x-min(x1,max(x0,p.x)))**2+(p.y-min(y1,max(y0,p.y)))**2 for p in points)
                x0,x1,y0,y1=min(borders,key=distance)
                for loop,p in zip(face.loops,points):
                    loop[uv].uv=(min(x1,max(x0,p.x)),min(y1,max(y0,p.y)))
            a,b,c=(loop[uv].uv.copy() for loop in face.loops)
            area=(b.x-a.x)*(c.y-a.y)-(b.y-a.y)*(c.x-a.x)
            if abs(area)<1.e-7:
                mid=(a+b+c)/3.
                for loop,off in zip(face.loops,((-.001,-.001),(.001,-.001),(0,.001))):
                    loop[uv].uv=(mid.x+off[0],mid.y+off[1])
        bm.to_mesh(ob.data)
        bm.free()
        ob.data.validate(verbose=False,clean_customdata=False)
        ob.data.update()


def pose_matrices(glb, variant):
    from mathutils import Matrix
    bones=glb.bone_data()
    skin=glb.doc["skins"][0]
    nodes=glb.doc["nodes"]
    parent={child:i for i,n in enumerate(nodes) for child in n.get("children",[])}
    key=lambda i: re.sub(r"_\d+$","",nodes[i]["name"].split(":")[-1])
    keys={i:key(i) for i in skin["joints"]}
    feral=variant=="runner"
    angles={"Spine1":(.14 if feral else .047,0.,.014),"Spine2":(.16 if feral else .035,0.,-.038),
            "Neck":(-.13 if feral else -.045,.045,.054),"Head":(-.051,-.08,-.021)}
    for side,sign in (("Left",1.),("Right",-1.)):
        if feral:
            angles[side+"Arm"]=(0.,.49 if sign>0 else 1.04,-sign*(1.12 if sign>0 else .34))
            angles[side+"ForeArm"]=(0.,-sign*(1.07 if sign>0 else .78),sign*(.68 if sign>0 else .44))
            angles[side+"UpLeg"]=(.34 if sign>0 else -.34,0.,-.035*sign)
            angles[side+"Leg"]=(-.44 if sign>0 else -.14,0.,0.)
        else:
            angles[side+"Arm"]=(0.,-sign*.22,-sign*(1.21 if sign>0 else 1.13))
            angles[side+"ForeArm"]=(0.,-sign*(.69 if sign>0 else .51),sign*.09)
            angles[side+"UpLeg"]=(.05*sign,0.,sign*.045)
        angles[side+"Hand"]=(.06,-sign*.19,-sign*.18)
        for j,finger in enumerate(("Index","Middle","Ring","Pinky","Thumb")):
            for kn in (1,2,3):
                angles[side+"Hand"+finger+str(kn)]=(0.,sign*(j-1.7)*.028 if kn==1 else 0.,
                                                     -sign*(.15+.029*j+(.13 if feral else 0.)))
    mats={}
    def calc(i):
        if i in mats:
            return mats[i]
        p=parent.get(i)
        while p is not None and p not in keys:
            p=parent.get(p)
        m=calc(p) if p is not None else Matrix.Identity(4)
        name=keys[i]
        if name in angles:
            x,y,z=angles[name]
            r=Matrix.Rotation(y,4,"Y")@Matrix.Rotation(z,4,"Z")@Matrix.Rotation(x,4,"X")
            head=V(bones[name])
            m=m@Matrix.Translation(head)@r@Matrix.Translation(-head)
        mats[i]=m
        return m
    ordered=np.array([np.array(calc(i)) for i in skin["joints"]])
    return ordered,{keys[i]:calc(i) for i in keys}


def tactical_alert(glb):
    """Sample the soldier's shipped alert clip, including its original shoulder articulation."""
    from mathutils import Matrix,Quaternion
    nodes=[n.copy() for n in glb.doc["nodes"]]
    parents={child:i for i,n in enumerate(nodes) for child in n.get("children",[])}
    animation=next(a for a in glb.doc["animations"] if a["name"]=="Zombie_EnemySpotted")
    for channel in animation["channels"]:
        sm=animation["samplers"][channel["sampler"]]
        times=glb.accessor(sm["input"]).ravel()
        index=int(np.clip(np.searchsorted(times,.24),0,len(times)-1))
        nodes[channel["target"]["node"]][channel["target"]["path"]]=glb.accessor(sm["output"])[index]
    world={}
    def global_pose(i):
        if i not in world:
            n=nodes[i]
            x,y,z,w=n.get("rotation",(0,0,0,1))
            m=Matrix.LocRotScale(V(n.get("translation",(0,0,0))),Quaternion((w,x,y,z)),V(n.get("scale",(1,1,1))))
            world[i]=global_pose(parents[i])@m if i in parents else m
        return world[i]
    skin=glb.doc["skins"][0]
    bind=glb.accessor(skin["inverseBindMatrices"]).reshape(-1,4,4).transpose(0,2,1)
    matrices=[global_pose(i)@Matrix(ib) for i,ib in zip(skin["joints"],bind)]
    keys=[re.sub(r"_\d+$","",nodes[i]["name"].split(":")[-1]) for i in skin["joints"]]
    # This clip stores a centimetre-to-metre scale on its root. The game strips that
    # native scale while normalizing the bind skeleton; apply it exactly once here too.
    hip=matrices[keys.index("Hips")]
    rest_hip=V(glb.bone_data()["Hips"])
    root=Matrix.Translation(rest_hip)@Matrix.Scale(1./hip.to_scale().x,4)@Matrix.Translation(-(hip@rest_hip))
    matrices=[root@m for m in matrices]
    return np.array([np.array(m) for m in matrices]),dict(zip(keys,matrices))


def review_material(label, path=None, normal_path=None, tint=(1.,1.,1.), rough=.75, scale=1., strength=.65, cull=False):
    mat=bpy.data.materials.new("Review "+label)
    nt=mat.node_tree
    bs=nt.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value=(*tint,1.)
    bs.inputs["Roughness"].default_value=rough
    uv=nt.nodes.new("ShaderNodeTexCoord").outputs["UV"]
    if scale!=1.:
        mapping=nt.nodes.new("ShaderNodeVectorMath")
        mapping.operation="SCALE"
        mapping.inputs["Scale"].default_value=scale
        nt.links.new(uv,mapping.inputs[0])
        uv=mapping.outputs[0]
    if path:
        tex=nt.nodes.new("ShaderNodeTexImage")
        tex.image=bpy.data.images.load(str(path),check_existing=True)
        nt.links.new(uv,tex.inputs[0])
        color=tex.outputs[0]
        if tint != (1.,1.,1.):
            mix=nt.nodes.new("ShaderNodeMixRGB")
            mix.blend_type="MULTIPLY"
            mix.inputs[0].default_value=1.
            mix.inputs[2].default_value=(*tint,1.)
            nt.links.new(color,mix.inputs[1])
            color=mix.outputs[0]
        nt.links.new(color,bs.inputs["Base Color"])
    if normal_path:
        tex=nt.nodes.new("ShaderNodeTexImage")
        tex.image=bpy.data.images.load(str(normal_path),check_existing=True)
        tex.image.colorspace_settings.name="Non-Color"
        nt.links.new(uv,tex.inputs[0])
        nm=nt.nodes.new("ShaderNodeNormalMap")
        nm.inputs["Strength"].default_value=strength
        nt.links.new(tex.outputs[0],nm.inputs[1])
        nt.links.new(nm.outputs[0],bs.inputs["Normal"])
    if cull:
        back=nt.nodes.new("ShaderNodeNewGeometry").outputs["Backfacing"]
        transparent=nt.nodes.new("ShaderNodeBsdfTransparent")
        mix=nt.nodes.new("ShaderNodeMixShader")
        nt.links.new(back,mix.inputs[0])
        nt.links.new(bs.outputs[0],mix.inputs[1])
        nt.links.new(transparent.outputs[0],mix.inputs[2])
        out=next(n for n in nt.nodes if n.type=="OUTPUT_MATERIAL")
        nt.links.new(mix.outputs[0],out.inputs["Surface"])
    return mat


def tactical_review_weights(glb,a,tri):
    # The shipping rig filters the torn coat islands when it binds its tactical mesh.
    # Reproduce those assignments for the posed Blender review of the same source.
    pos=a["POSITION"]
    joints=a["JOINTS_0"].copy()
    weights=a["WEIGHTS_0"].copy()
    _,weld=np.unique(np.rint(pos*228.),axis=0,return_inverse=True)
    parent=np.arange(max(weld)+1)
    def find(i):
        while parent[i]!=i:
            parent[i]=parent[parent[i]]
            i=parent[i]
        return i
    for i,j,k in weld[tri]:
        a0,b0,c0=find(i),find(j),find(k)
        parent[a0]=parent[b0]=parent[c0]=min(a0,b0,c0)
    labels=np.array([find(i) for i in weld])
    names=[re.sub(r"_\d+$","",glb.doc["nodes"][i]["name"].split(":")[-1]) for i in glb.doc["skins"][0]["joints"]]
    bones=glb.bone_data()
    classes=np.array([1 if "Spine" in n or "Hips" in n else
                      (2 if "Left" in n else 3) if "Arm" in n or "Hand" in n else 0 for n in names])
    hide=np.zeros(len(pos),bool)
    for label in np.unique(labels):
        idx=np.flatnonzero(labels==label)
        if len(idx)>1500:
            continue
        n=len(idx)
        groups=classes[joints[idx]]
        torso=weights[idx][groups==1].sum()
        if torso<.05*n:
            continue
        cen=pos[idx].mean(0)
        aw=[weights[idx][groups==i].sum() for i in (2,3)]
        arm=int(np.argmax(aw))+2
        span={}
        for ic,side in ((2,"Left"),(3,"Right")):
            base=bones[side+"Arm"]
            axis=bones[side+"Hand"]-base
            u=(cen-base)@axis/(axis@axis)
            span[ic]=((pos[idx]-base)@axis/(axis@axis)).max()
            if .25<u<1.05 and (base+axis*u)[1]-cen[1]>.22*np.linalg.norm(axis):
                hide[idx]=True
        if max(aw)<.05*n:
            continue
        keep=1 if span[arm]<.15 or torso>=max(aw) else arm
        original=weights[idx]
        correct=original.copy()
        correct[groups>=2 if keep==1 else groups==1]=0.
        total=correct.sum(1)
        empty=total<1.e-4
        if np.any(empty):
            pool=groups==keep
            best=np.bincount(joints[idx][pool],weights=original[pool],minlength=len(names)).argmax()
            joints[idx[empty],0]=best
            correct[empty,0]=1.
            total[empty]=1.
        weights[idx]=correct/total[:,None]
    return joints,weights,tri[~np.any(hide[tri],axis=1)]


def character_review(variant,work):
    tactical=variant=="tactical"
    prefix="tactical" if tactical else "runner"
    source=Glb(MODELS/f"zombie_{prefix}.glb")
    normalizer=.01 if tactical else SCALES[variant]
    offset=np.array((0,1.14 if tactical else 0,0))
    mats,bones=tactical_alert(source) if tactical else pose_matrices(source,variant)
    def tex(index):
        image=source.doc["images"][source.doc["textures"][index]["source"]]
        name=image["name"]
        authored=MODELS/f"zombie_{prefix}_{name}.jpg"
        if authored.is_file():
            return authored
        fallback=work/f"source_{prefix}_{name}.jpg"
        fallback.write_bytes(source.image_bytes(source.doc["textures"][index]["source"]))
        return fallback
    material=[]
    for m in source.doc["materials"]:
        pbr=m.get("pbrMetallicRoughness",{})
        n=m["name"]
        normal=tex(m["normalTexture"]["index"]) if "normalTexture" in m else None
        albedo=tex(pbr["baseColorTexture"]["index"]) if "baseColorTexture" in pbr else None
        tint=tuple(pbr.get("baseColorFactor",(1.,1.,1.))[:3])
        rough=pbr.get("roughnessFactor",.76)
        txscale=pbr.get("baseColorTexture",{}).get("extensions",{}).get("KHR_texture_transform",{}).get("scale",(1.,1.))[0]
        if "Rags" in n:
            albedo=TEXTURES/"zombie_cloth_albedo.jpg"
            tint=(.56,.52,.46) if variant=="patient" else (.37,.33,.28)
            rough,txscale=.91,2.2
        elif n=="NecroticDermis":
            albedo=TEXTURES/"tactical_dermis_clean.jpg"
            tint,rough=(1.,1.,1.),.70
        elif n=="SoddenFieldCoat":
            albedo,normal=TEXTURES/"torn_field_canvas.jpg",TEXTURES/"torn_field_canvas_normal.jpg"
            tint,rough=(.53,.545,.47),.88
        elif "FoggedEye" in n:
            tint={"FoggedEye2":(.66,.54,.48),"FoggedEye1":(.28,.34,.32),"FoggedEye0":(.015,.015,.020)}[n]
            rough=.09
        elif n=="OldIvory":
            tint,rough=(.69,.59,.49),.42
        elif n=="FrostedPile":
            tint,rough=(.56,.58,.62),.94
        elif n=="SmokedVisor":
            tint,rough=(.16,.17,.18),.18
        cloth_shader=any(word in n.lower() for word in ("rags","parka","coat","webbing","collar"))
        material.append(review_material(n,albedo,normal,tint,rough,txscale,cull=cloth_shader))
    for i,mesh in enumerate(source.doc["meshes"]):
        for j in range(len(mesh["primitives"])):
            a,tri,mi=source.primitive(i,j)
            vertices=np.column_stack((a["POSITION"],np.ones(len(a["POSITION"]))))
            jo,we=a["JOINTS_0"],a["WEIGHTS_0"]
            if tactical and i==1:
                jo,we,tri=tactical_review_weights(source,a,tri)
            weighted=mats[jo]*we[:,:,None,None]
            transforms=np.sum(weighted,axis=1)
            posed=np.einsum("nij,nj->ni",transforms,vertices)[:,:3]*normalizer+offset
            norm=np.einsum("nij,nj->ni",transforms[:,:3,:3],a["NORMAL"])
            norm/=np.maximum(1.e-10,np.linalg.norm(norm,axis=1))[:,None]
            geom=bpy.data.meshes.new(mesh["name"])
            geom.from_pydata(np.column_stack((posed[:,0],-posed[:,2],posed[:,1])).tolist(),[],tri.tolist())
            geom.materials.append(material[mi])
            layer=geom.uv_layers.new(name="Surface")
            uv=a["TEXCOORD_0"].copy()
            uv[:,1]=1.-uv[:,1]
            layer.data.foreach_set("uv",uv[tri].astype(np.float32).ravel())
            geom.polygons.foreach_set("use_smooth",np.ones(len(geom.polygons),bool))
            geom.normals_split_custom_set_from_vertices(np.column_stack((norm[:,0],-norm[:,2],norm[:,1])).tolist())
            geom.update()
            ob=bpy.data.objects.new(mesh["name"],geom)
            bpy.context.collection.objects.link(ob)
    if not tactical:
        before=set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=str(MODELS/f"zombie_kit_{variant}.glb"))
        from mathutils import Matrix
        to_blender=Matrix.Rotation(math.pi/2.,4,"X")
        scales=Matrix.Scale(normalizer,4)
        for ob in set(bpy.data.objects)-before:
            if ob.type!="MESH":
                continue
            b=ob.name.split("__")[0]
            ob.matrix_world=to_blender@scales@bones[b]@scales.inverted()@to_blender.inverted()
    def at(bone,p):
        return V(np.array(bones[bone]@V(p))*normalizer+offset)
    if tactical:
        return {"face":at("Head",(0,60,5)),"chest":at("Spine2",(0,33,4)),"center":at("Spine1",(0,15,0))}
    return {"face":at("Head",(.001,2.010,.080)),"chest":at("Spine2",(0,1.72,.055)),
            "center":at("Spine1",(0,1.53,.015)),"back":at("Spine2",(0,1.64,-.092)),
            "hand":at("LeftHand",source.bone_data()["LeftHand"])}


def bw(p):
    return V((p[0],-p[2],p[1]))


def studio_camera():
    sc=bpy.context.scene
    sc.render.engine="CYCLES"
    sc.cycles.samples=10
    sc.cycles.use_denoising=True
    sc.cycles.max_bounces=4
    sc.render.resolution_percentage=100
    sc.render.image_settings.file_format="JPEG"
    sc.render.image_settings.quality=94
    sc.view_settings.view_transform="AgX"
    sc.view_settings.exposure=-.28
    sc.world=bpy.data.worlds.new("Neutral studio")
    cam=bpy.data.cameras.new("Camera")
    ob=bpy.data.objects.new("Camera",cam)
    sc.collection.objects.link(ob)
    sc.camera=ob
    return ob


def render_frame(variant,title,anchors,cam,work,size):
    sc=bpy.context.scene
    for lamp in list(bpy.data.objects):
        if lamp.type=="LIGHT":
            bpy.data.objects.remove(lamp,do_unlink=True)
    dark=title=="beam"
    bg=sc.world.node_tree.nodes.get("Background")
    bg.inputs[0].default_value=(.005,.007,.008,1) if dark else (.28,.285,.29,1.)
    bg.inputs[1].default_value=.16 if dark else .54
    face=anchors["face"]
    if title=="studio":
        ctr=anchors["chest"]-V((0,.07,0)) if variant=="tactical" else anchors["center"]+V((0,.02,0))
        vec=V((-.47,.10,1.)).normalized()
        space=1.18 if variant=="tactical" else 1.55
    elif title=="face":
        ctr=face+V((0,.003,.015))
        vec=V((-.21,.04,1.)).normalized()
        space=.444 if variant!="tactical" else .49
    elif dark:
        ctr=anchors["chest"].lerp(face,.34)
        vec=V((.18,-.058,1.)).normalized()
        space=.89
    else:
        if title=="hand":
            ctr=anchors.get("hand",anchors["chest"])+V((0,-.040,.016))
            vec=V((-.34,.48,1.)).normalized()
            space=.45
        else:
            ctr=anchors.get("back",anchors["chest"])+V((0,.01,0))
            vec=V((.53,.18,-1.)).normalized()
            space=.84
    target=bw(ctr)
    cam.location=target+bw(vec)*3.
    cam.rotation_euler=(target-cam.location).to_track_quat("-Z","Y").to_euler()
    cam.data.type="ORTHO"
    cam.data.ortho_scale=space
    def lamp(name,kind,pos,aim,energy,color,radius):
        l=bpy.data.lights.new(name,kind)
        l.energy=energy
        l.color=color
        if kind=="AREA":
            l.shape="DISK"
            l.size=radius
        else:
            l.shadow_soft_size=radius
            l.spot_size=.64 if dark else .86
            l.spot_blend=.77
        light=bpy.data.objects.new(name,l)
        sc.collection.objects.link(light)
        light.location=bw(pos)
        light.rotation_euler=(bw(aim)-light.location).to_track_quat("-Z","Y").to_euler()
    if dark:
        lamp("Flashlight","SPOT",ctr+vec*1.32+V((-.084,.07,0)),face+V((0,-.13,0)),105.,
             (.89,.94,1.),.028)
        lamp("Tunnel bounce","AREA",ctr+V((1.,.43,-.87)),ctr,15.,(.37,.52,.58),.8)
    else:
        front=-1. if title=="back" else 1.
        lamp("Key","AREA",ctr+V((-.84,1.13,1.12*front)),ctr,150.,(1.,.935,.88),.78)
        lamp("Fill","AREA",ctr+V((1.15,.23,1.05*front)),ctr,83.,(.84,.92,1.),.91)
        lamp("Edge","AREA",ctr+V((.28,.93,-.90*front)),ctr,165.,(.92,.96,1.),.62)
        if title=="face":
            lamp("Eye reflection","AREA",ctr+V((-.13,.12,.63)),ctr,4.4,(1.,.96,.90),.067)
    sc.render.resolution_x=size
    sc.render.resolution_y=size
    sc.render.filepath=str(work/f"{variant}_{title}.jpg")
    bpy.ops.render.render(write_still=True)


def preview_variant(variant,work,size):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    anchors=character_review(variant,work)
    camera=studio_camera()
    for shot in ("studio","face","back","beam",*(("hand",) if variant!="tactical" else ())):
        render_frame(variant,shot,anchors,camera,work,size)


def contact_sheet(work,out):
    from PIL import Image, ImageDraw, ImageFont
    names={"patient":"ASYLUM PATIENT","runner":"RUNNER","tactical":"TACTICAL SOLDIER"}
    shots=[("studio","STUDIO  /  THREE-QUARTER"),("face","FACIAL DETAIL"),
           ("back","REVERSE  /  WRIST DETAIL"),("beam","FLASHLIGHT")]
    font_paths=[Path(os.environ.get("WINDIR","C:/Windows"))/"Fonts"/"segoeuib.ttf",
                Path("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf")]
    def font(px):
        fp=next((p for p in font_paths if p.is_file()),None)
        return ImageFont.truetype(str(fp),px) if fp else ImageFont.load_default(size=px)
    cell=Image.open(work/"patient_face.jpg").width
    gap=10
    margin=22
    row=cell+54
    width=2*margin+4*cell+3*gap
    canvas=Image.new("RGB",(width,70+3*row+margin),(24,26,27))
    d=ImageDraw.Draw(canvas)
    d.text((margin,12),"DEADCAM  /  BLACKOUT",font=font(28),fill=(235,232,225))
    for i,(variant,label) in enumerate(names.items()):
        y=60+i*row
        d.text((margin,y),label,font=font(21),fill=(226,221,209))
        for j,(shot,caption) in enumerate(shots):
            x=margin+j*(cell+gap)
            if variant=="tactical" and shot=="back":
                caption="REVERSE  /  FIELD GEAR"
            d.text((x+cell-8,y+7),caption,font=font(12),fill=(172,174,169),anchor="ra")
            canvas.paste(Image.open(work/f"{variant}_{shot}.jpg"),(x,y+32))
            if shot=="back" and variant!="tactical":
                inset=Image.open(work/f"{variant}_hand.jpg")
                inset.thumbnail((cell*2//5,cell*2//5))
                dx,dy=x+cell-inset.width-8,y+32+cell-inset.height-8
                d.rectangle((dx-2,dy-2,dx+inset.width+1,dy+inset.height+1),fill=(51,54,52))
                canvas.paste(inset,(dx,dy))
    out.parent.mkdir(parents=True,exist_ok=True)
    canvas.save(out,quality=93,subsampling=0,optimize=True)


def validate(path,variant):
    from PIL import Image
    glb=Glb(path)
    tris=0
    bones=set(Glb(MODELS/"zombie_runner.glb").bone_data())
    for n in glb.doc["nodes"]:
        assert re.fullmatch(r"[A-Za-z0-9]+__[A-Za-z0-9]+",n["name"]),n["name"]
        assert n["name"].split("__")[0] in bones
        assert not set(n)&{"translation","rotation","scale","matrix","skin"}
        for idx in range(len(glb.doc["meshes"][n["mesh"]]["primitives"])):
            a,t,_=glb.primitive(n["mesh"],idx)
            assert {"NORMAL","TANGENT","TEXCOORD_0"}.issubset(a),n["name"]
            p=a["POSITION"][t]
            assert np.all(np.linalg.norm(np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0]),axis=1)>1.e-12),n["name"]
            uv=a["TEXCOORD_0"]
            assert np.isfinite(uv).all() and uv.min()>=0. and uv.max()<=1.,n["name"]
            ab,ac=uv[t[:,1]]-uv[t[:,0]],uv[t[:,2]]-uv[t[:,0]]
            assert np.all(np.abs(ab[:,0]*ac[:,1]-ab[:,1]*ac[:,0])>1.e-12),n["name"]
            tris+=len(t)
    for i,item in enumerate(glb.doc["images"]):
        im=Image.open(io.BytesIO(glb.image_bytes(i)))
        assert im.format=="JPEG" and max(im.size)<=1024
    assert len(glb.doc["materials"])==2 and len(glb.doc["images"])==3
    for m in glb.doc["materials"]:
        assert m["occlusionTexture"]["index"]==m["pbrMetallicRoughness"]["metallicRoughnessTexture"]["index"]
        assert "normalTexture" in m and "baseColorTexture" in m["pbrMetallicRoughness"]
    assert tris<12000 and path.stat().st_size<2500000
    print(f"{variant}: {path.stat().st_size:,} bytes, {tris:,} triangles; "+
          ", ".join(sorted({n["name"].split("__")[0] for n in glb.doc["nodes"]})),flush=True)


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--work",type=Path,default=Path(tempfile.gettempdir())/"deadcam_basic_runner")
    parser.add_argument("--preview",type=Path)
    parser.add_argument("--size",type=int,default=626)
    parser.add_argument("--stage",choices=("all","maps","models","renders","check","sheet"),default="all")
    args=parser.parse_args(sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else sys.argv[1:])
    args.work.mkdir(parents=True,exist_ok=True)
    if args.stage=="maps":
        bake_textures(args.work)
        return
    if args.stage=="check":
        for variant in SCALES:
            validate(MODELS/f"zombie_kit_{variant}.glb",variant)
        return
    if args.stage=="sheet":
        contact_sheet(args.work,args.preview)
        return
    global bpy,V
    import bpy
    from mathutils import Vector as V
    sys.path.insert(0,str(Path(__file__).resolve().parent))
    external=os.environ.get("DEADCAM_PYTHON") or shutil.which("python") or "python3"
    def external_step(stage):
        command=[external,str(Path(__file__).resolve()),"--stage",stage,"--work",str(args.work)]
        if args.preview:
            command+=["--preview",str(args.preview)]
        subprocess.run(command,check=True)
    if args.stage=="all":
        external_step("maps")
    if args.stage in ("all","models"):
        rest=Rest(Glb(MODELS/"zombie_runner.glb"))
        for variant in SCALES:
            bpy.ops.wm.read_factory_settings(use_empty=True)
            assemble(variant,rest,args.work)
        external_step("check")
    if args.preview and args.stage in ("all","renders"):
        for variant in ("patient","runner","tactical"):
            preview_variant(variant,args.work,args.size)
        external_step("sheet")


if __name__=="__main__":
    main()
