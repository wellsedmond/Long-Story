"""Fit Long's padded gloves in wrist space and animate a relaxed grip."""
import numpy as np


def axes(side):
    sign = 1 if side == 'l' else -1
    # Wrist to fingertips, index to pinky, and outward through the pads.
    return np.array([[sign*.696, -.718, 0], [sign*.718, .696, 0], [0, 0, 1]]) / np.array([[np.hypot(.696,.718)], [np.hypot(.696,.718)], [1]])


def fit(points, ids, names, bind):
    points = points.copy()
    for side in ('l','r'):
        wrist = names.index('hand_'+side)
        basis = axes(side)
        for digit, length in [('thumb',.91),('index',.96),('middle',1.04),
                              ('ring',.98),('pinky',.80)]:
            bones = [names.index(f'{digit}_{i:02}_{side}') for i in range(1,4)]
            mask = np.isin(ids,bones)
            local = (points[mask]-bind[wrist]) @ basis.T
            if digit=='thumb':
                # Seat the thumb under the index pad, on the palm side.
                local[:,0] = .04+(local[:,0]-.04)*length
                local[:,1] -= .009
                local[:,2] -= .078
            else:
                local[:,0] = .09+(local[:,0]-.09)*length
            points[mask] = bind[wrist]+local @ basis
    return points


def grip(rot, mode, t):
    def turn(axis, degrees):
        a = np.deg2rad(degrees)*.5
        return [*(axis*np.sin(a)),np.cos(a)]

    for side, sign in [('l',1),('r',-1)]:
        forward, across, _ = axes(side)
        swing = sign*np.sin(2*np.pi*t)
        effort = {'Walk':.23,'Run':.85,'Climb':.7,'Roll':.6,'Vault':-.25}.get(mode,0)
        rot['hand_'+side] = turn(forward, -sign*(68-10*effort+3*swing))
        for digit, base in [('index',12),('middle',17),('ring',21),('pinky',25)]:
            bend = base+effort*17+(1+effort*3)*swing
            for i,angle in enumerate((bend,bend*1.35,bend*.72),1):
                rot[f'{digit}_{i:02}_{side}'] = turn(sign*across,angle)
        for i,angle in enumerate((14,19,24),1):
            rot[f'thumb_{i:02}_{side}'] = turn(sign*across,angle+effort*6)
    return rot
