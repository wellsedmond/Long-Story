"""Tailoring for SK_Long_Jersey in References/Long.glb (metres)."""
import numpy as np


def smooth(x):
    t = np.clip(x, 0, 1)
    return t*t*(3-2*t)


def tailor(attr, faces, names):
    p, n, uv, joints, weights = (attr[key] for key in
        ('POSITION','NORMAL','TEXCOORD_0','JOINTS_0','WEIGHTS_0'))
    assert len(p) == 8520
    # Roll the sleeve crown into the shoulder. Anchor its inner end to
    # the chest so raising the arm doesn't expose a circular end cap.
    for start, side in [(3295,1), (4154,-1)]:
        sleeve = slice(start, start+859)
        x, y, z = p[sleeve].T
        along = (side*x-.24)*.696 + (1.48-y)*.718
        blend = smooth((.19-along)/.24)
        inner = smooth((.35-side*x)/.19)
        anchor = blend*(.32+.68*inner)
        weights[sleeve] *= 1-anchor[:,None]
        joints[sleeve,3] = names.index('spine_02')
        weights[sleeve,3] = anchor
        x -= side*.047*blend
        y -= blend*(.018+.016*(1-inner))
        z *= 1-.12*blend
        # Blend toward the normal of a continuous sloping shoulder.
        target = np.column_stack((side*np.maximum(0,side*x-.155)*5,
                                  np.maximum(0,y-1.41)*9,z*7))
        target /= np.maximum(np.linalg.norm(target,axis=1,keepdims=True),.001)
        amount = .9*blend[:,None]
        n[sleeve] = (1-amount)*n[sleeve]+amount*target

    # Rasterize the original emblem from the front, retaining its color
    # layers. The first 512 rows of Long's atlas are unused.
    logo = (faces[:,0]>=5013)&(faces[:,0]<6164)
    patch = np.full((480,640,3),[3,29,65],dtype=np.uint8)
    depth = np.full(patch.shape[:2],-np.inf)
    xy = (p[:,:2]-[0,1.26])*[900,-900]+[320,240]
    for tri in faces[logo]:
        points = xy[tri]
        x0,y0 = np.floor(points.min(0)).astype(int)
        x1,y1 = np.ceil(points.max(0)).astype(int)
        grid = np.mgrid[y0:y1+1,x0:x1+1]
        a,b,c = points
        mat = np.array([a-c,b-c]).T
        if abs(np.linalg.det(mat))<1e-7:
            continue
        u,v = np.linalg.solve(mat,grid[::-1].reshape(2,-1)-c[:,None])
        w = 1-u-v
        d = np.array([u,v,w]).T @ p[tri,2]
        yy,xx = grid.reshape(2,-1)
        keep = (u>=0)&(v>=0)&(w>=0)&(d>depth[yy,xx])
        yy,xx = yy[keep],xx[keep]
        depth[yy,xx] = d[keep]
        band = int(uv[tri[0],1]*16)
        yarn = {13:[255,190,35],14:[247,78,7],15:[3,29,65]}[band]
        stitch = .91+.09*np.cos(2*np.pi*(xx+.54*yy)/3.3)
        patch[yy,xx] = np.round(stitch[:,None]*yarn)
    # Reuse the removed emblem's vertex slots for a UV seam. Each panel
    # vertex has exactly the position, normal and skin weights of the shirt.
    faces = faces[~logo].copy()
    center = p[faces].mean(1)
    panel = ((faces[:,0]<1618)&(center[:,2]>.065)&
             (center[:,1]>1.07)&(center[:,1]<1.46))
    original, remap = np.unique(faces[panel],return_inverse=True)
    seam = np.arange(5013,5013+len(original))
    assert seam[-1]<6164
    for data in attr.values():
        data[seam] = data[original]
    uv[seam] = (xy[original]+[128.5,16.5])/4096
    faces[panel] = seam[remap.reshape(-1,3)]
    return faces, patch
