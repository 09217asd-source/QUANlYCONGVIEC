"""Small BPMN 2.0 builder: pools/lanes on a grid, orthogonal auto-routing, DI output.

Usage (see specs.py):
    d = Diagram('P1_...', 'P1 — Tên quy trình')
    d.pool('KH', 'Khách hàng', blackbox=True)
    d.pool('CT', 'Công ty', lanes=[('KD', 'Kinh doanh'), ...])
    d.n('A01', 'startEvent', 'Nhận yêu cầu', 'KD', 0, ev='message')
    d.f('A01', 'A02')
    d.m('A03', 'KH', 'Thư chào phí')
    xml = d.to_xml()
"""
from xml.sax.saxutils import escape, quoteattr

SIZE = {
    'task': (140, 80), 'userTask': (140, 80), 'serviceTask': (140, 80), 'sendTask': (140, 80),
    'receiveTask': (140, 80), 'manualTask': (140, 80), 'businessRuleTask': (140, 80),
    'scriptTask': (140, 80), 'callActivity': (150, 84), 'subProcess': (140, 80),
    'startEvent': (36, 36), 'endEvent': (36, 36), 'intermediateCatchEvent': (36, 36),
    'intermediateThrowEvent': (36, 36), 'boundaryEvent': (36, 36),
    'exclusiveGateway': (50, 50), 'parallelGateway': (50, 50), 'eventBasedGateway': (50, 50),
    'inclusiveGateway': (50, 50),
}
EVENTS = {'startEvent', 'endEvent', 'intermediateCatchEvent', 'intermediateThrowEvent', 'boundaryEvent'}
GATEWAYS = {'exclusiveGateway', 'parallelGateway', 'eventBasedGateway', 'inclusiveGateway'}
EVDEF = {'message': 'messageEventDefinition', 'timer': 'timerEventDefinition',
         'signal': 'signalEventDefinition', 'error': 'errorEventDefinition',
         'terminate': 'terminateEventDefinition', 'escalation': 'escalationEventDefinition',
         'conditional': 'conditionalEventDefinition'}

# status -> (fill, stroke)
STATUS = {
    'co':   ('#E6F4EA', '#1E7B34'),   # đã có trong mã nguồn
    'sua':  ('#FFF3D6', '#A06800'),   # có nhưng phải sửa / chưa nối
    'chua': ('#FDE4E6', '#C0272D'),   # chưa có, phải bổ sung
}
STATUS_TEXT = {
    'co': 'Đã có trong mã nguồn',
    'sua': 'Có nhưng phải sửa / chưa nối',
    'chua': 'Chưa có — phải bổ sung',
}

POOL_HDR = 30      # pool name strip
LANE_HDR = 30      # lane name strip
LPAD = 24          # vertical padding inside a lane
RH = 116           # row height
GAP = 54           # horizontal gap between columns
POOL_GAP = 64      # vertical gap between pools
BB_H = 64          # black-box pool height
X0 = 40
Y0 = 40


def exits(side):
    """via-filter: route must leave the source from `side` (r/t/b)."""
    return lambda c, a, b: tuple(c[0]) == tuple(a.anchor(side))


def enters(side):
    return lambda c, a, b: tuple(c[-1]) == tuple(b.anchor(side))


class Node:
    def __init__(self, id, typ, name, lane, col, row=0, st=None, ev=None, attached=None,
                 interrupting=True, dx=0, dy=0, label_side=None):
        self.id, self.typ, self.name, self.lane, self.col, self.row = id, typ, name, lane, col, row
        self.st, self.ev, self.attached, self.interrupting = st, ev, attached, interrupting
        self.w, self.h = SIZE[typ]
        self.dx, self.dy = dx, dy
        self.label_side = label_side
        self.inc, self.out = [], []

    # geometry (filled by layout)
    @property
    def cx(self):
        return self.x + self.w / 2

    @property
    def cy(self):
        return self.y + self.h / 2

    def anchor(self, side):
        return {'r': (self.x + self.w, self.cy), 'l': (self.x, self.cy),
                't': (self.cx, self.y), 'b': (self.cx, self.y + self.h)}[side]

    def box(self, pad=0):
        return (self.x - pad, self.y - pad, self.x + self.w + pad, self.y + self.h + pad)


class Diagram:
    def __init__(self, key, title):
        self.key, self.title = key, title
        self.pools = []          # dicts
        self.nodes = {}
        self.order = []
        self.flows = []          # dicts
        self.msgs = []
        self.notes = []
        self.legend = None
        self._fid = 0

    # ---------- spec API ----------
    def pool(self, pid, name, lanes=None, blackbox=False):
        self.pools.append({'id': pid, 'name': name, 'blackbox': blackbox,
                           'lanes': [{'id': l[0], 'name': l[1]} for l in (lanes or [])]})

    def n(self, id, typ, name, lane, col, row=0, st=None, ev=None, **kw):
        node = Node(id, typ, name, lane, col, row, st, ev, **kw)
        self.nodes[id] = node
        self.order.append(id)
        return node

    def b(self, id, host, name, ev='timer', interrupting=False, frac=0.75, st=None):
        """Boundary event attached to the bottom edge of `host`."""
        h = self.nodes[host]
        node = Node(id, 'boundaryEvent', name, h.lane, h.col, h.row, st, ev,
                    attached=host, interrupting=interrupting)
        node.frac = frac
        self.nodes[id] = node
        self.order.append(id)
        return node

    def f(self, s, t, name=None, via=None, pts=None, lab=None):
        self._fid += 1
        fid = 'Flow_%s_%02d' % (self.key.split('_')[0], self._fid)
        self.flows.append({'id': fid, 's': s, 't': t, 'name': name, 'via': via, 'pts': pts, 'lab': lab})
        self.nodes[s].out.append(fid)
        self.nodes[t].inc.append(fid)

    def m(self, s, t, name=None, dx=0, lab=None, side=None):
        mid = 'Msg_%s_%02d' % (self.key.split('_')[0], len(self.msgs) + 1)
        self.msgs.append({'id': mid, 's': s, 't': t, 'name': name, 'dx': dx, 'lab': lab,
                          'side': side or ('l' if dx < 0 else 'r')})

    def note(self, node, text, dx=0, dy=-110, w=200, h=None, assoc=True, at=None):
        """at=(lane, col, row[, xshift]) pins the note to a grid cell (the lane grows if needed)."""
        nid = 'Note_%s_%02d' % (self.key.split('_')[0], len(self.notes) + 1)
        self.notes.append({'id': nid, 'node': node, 'text': text, 'dx': dx, 'dy': dy, 'w': w,
                           'h': h, 'assoc': assoc, 'at': at})

    # ---------- layout ----------
    def layout(self):
        ncols = max(n.col for n in self.nodes.values()) + 1
        colw = [0] * ncols
        for n in self.nodes.values():
            if n.typ == 'boundaryEvent':
                continue
            colw[n.col] = max(colw[n.col], n.w)
        colw = [(w or 40) + GAP for w in colw]
        content_x = X0 + POOL_HDR + LANE_HDR + 20
        self.colx = []
        x = content_x
        for w in colw:
            self.colx.append(x)
            x += w
        self.colw = colw
        width = x - X0 + 10
        self.width = width
        y = Y0
        self.lane_geo = {}
        for p in self.pools:
            p['x'], p['y'], p['w'] = X0, y, width
            if p['blackbox']:
                p['h'] = BB_H
                y += BB_H + POOL_GAP
                continue
            ly = y
            for ln in p['lanes']:
                rows = [n.row for n in self.nodes.values() if n.lane == ln['id']]
                rows += [nt['at'][2] for nt in self.notes if nt.get('at') and nt['at'][0] == ln['id']]
                nrows = (max(rows) + 1) if rows else 1
                ln['rows'] = nrows
                ln['x'], ln['y'] = X0 + POOL_HDR, ly
                ln['w'] = width - POOL_HDR
                ln['h'] = nrows * RH + 2 * LPAD
                self.lane_geo[ln['id']] = ln
                ln['pool'] = p['id']
                ly += ln['h']
            p['h'] = ly - y
            y = ly + POOL_GAP
        self.height = y - POOL_GAP - Y0
        for n in self.nodes.values():
            if n.typ == 'boundaryEvent':
                continue
            ln = self.lane_geo[n.lane]
            cx = self.colx[n.col] + (self.colw[n.col] - GAP) / 2 + n.dx
            cy = ln['y'] + LPAD + n.row * RH + RH / 2 + n.dy
            n.x, n.y = cx - n.w / 2, cy - n.h / 2
        for n in self.nodes.values():
            if n.typ == 'boundaryEvent':
                h = self.nodes[n.attached]
                n.x = h.x + h.w * n.frac - n.w / 2
                n.y = h.y + h.h - n.h / 2
        # channels: horizontal free corridors (row boundaries inside each lane)
        self.channels = []
        for ln in self.lane_geo.values():
            for k in range(ln['rows'] + 1):
                self.channels.append(ln['y'] + LPAD + k * RH)
        self.pool_of_lane = {ln['id']: ln['pool'] for ln in self.lane_geo.values()}

    # ---------- routing ----------
    def _obstacles(self, a, b):
        skip = {a.id, b.id}
        for n in (a, b):
            if n.typ == 'boundaryEvent':
                skip.add(n.attached)
        out = []
        for n in self.nodes.values():
            if n.id in skip:
                continue
            out.append(n.box(6))
        for nt in getattr(self, 'note_boxes', []):
            out.append(nt)
        return out

    @staticmethod
    def _seg_hits(p, q, box):
        x1, y1, x2, y2 = box
        if abs(p[0] - q[0]) < 0.5:  # vertical
            x = p[0]
            lo, hi = sorted((p[1], q[1]))
            return x1 < x < x2 and lo < y2 and hi > y1
        y = p[1]
        lo, hi = sorted((p[0], q[0]))
        return y1 < y < y2 and lo < x2 and hi > x1

    def _score(self, pts, a, b, used):
        obs = self._obstacles(a, b)
        s = 0
        for i in range(len(pts) - 1):
            p, q = pts[i], pts[i + 1]
            if abs(p[0] - q[0]) > 0.5 and abs(p[1] - q[1]) > 0.5:
                s += 100000  # diagonal: invalid
            for bx in obs:
                if self._seg_hits(p, q, bx):
                    s += 5000
            # overlap / crossing with already routed segments
            for (u, v, us, ut) in used:
                if us == a.id or ut == b.id:
                    continue
                s += self._seg_interact(p, q, u, v)
            s += (abs(p[0] - q[0]) + abs(p[1] - q[1])) / 40
        # backwards horizontal travel through the source or target box is ugly
        s += (len(pts) - 2) * 18
        # entering a node against its flow (from right side) is discouraged
        return s

    @staticmethod
    def _seg_interact(p, q, u, v):
        pv = abs(p[0] - q[0]) < 0.5
        uv = abs(u[0] - v[0]) < 0.5
        if pv and uv:
            if abs(p[0] - u[0]) < 4:
                lo = max(min(p[1], q[1]), min(u[1], v[1]))
                hi = min(max(p[1], q[1]), max(u[1], v[1]))
                if hi - lo > 2:
                    return 700
            return 0
        if not pv and not uv:
            if abs(p[1] - u[1]) < 4:
                lo = max(min(p[0], q[0]), min(u[0], v[0]))
                hi = min(max(p[0], q[0]), max(u[0], v[0]))
                if hi - lo > 2:
                    return 700
            return 0
        # perpendicular crossing
        if pv:
            x, ylo, yhi = p[0], min(p[1], q[1]), max(p[1], q[1])
            y, xlo, xhi = u[1], min(u[0], v[0]), max(u[0], v[0])
        else:
            x, ylo, yhi = u[0], min(u[1], v[1]), max(u[1], v[1])
            y, xlo, xhi = p[1], min(p[0], q[0]), max(p[0], q[0])
        if xlo + 1 < x < xhi - 1 and ylo + 1 < y < yhi - 1:
            return 40
        return 0

    def _gap_xs(self, a, b):
        """x positions of the free vertical corridors (column gaps) between a and b."""
        xs = []
        for c in range(len(self.colx)):
            gx = self.colx[c] + self.colw[c] - GAP / 2
            xs.append(gx)
        xs.append(self.colx[0] - GAP / 2)
        return xs

    def _candidates(self, a, b):
        C = []
        ar, al, at, ab = a.anchor('r'), a.anchor('l'), a.anchor('t'), a.anchor('b')
        br, bl, bt, bb = b.anchor('r'), b.anchor('l'), b.anchor('t'), b.anchor('b')
        if a.typ == 'boundaryEvent':
            # leave downward only
            for ych in self.channels + [b.cy]:
                if ych > ab[1] + 5:
                    C.append([ab, (ab[0], ych), (bl[0] - 18, ych), (bl[0] - 18, b.cy), bl] if abs(ych - b.cy) > 1
                             else [ab, (ab[0], b.cy), bl])
                    C.append([ab, (ab[0], ych), (b.cx, ych), (b.cx, bt[1] if ych < b.y else bb[1])])
            if abs(ab[0] - b.cx) < 1:
                C.append([ab, bt])
            return C
        same_row = abs(a.cy - b.cy) < 1
        if same_row and b.x > a.x + a.w:
            C.append([ar, bl])
        gx = self._gap_xs(a, b)
        if b.x > a.x + a.w + 8:
            for xm in gx:
                if a.x + a.w + 8 < xm < b.x - 8 and not same_row:
                    C.append([ar, (xm, a.cy), (xm, b.cy), bl])
        if not same_row:
            if b.x > a.cx + 8:
                side = at if b.cy < a.cy else ab
                C.append([side, (a.cx, b.cy), bl])
            if b.cx > a.x + a.w + 8:
                side = bb if b.cy < a.cy else bt
                C.append([ar, (b.cx, a.cy), side])
            if abs(a.cx - b.cx) < 1:
                C.append([at if b.cy < a.cy else ab, bb if b.cy < a.cy else bt])
        for ych in self.channels:
            if a.y - 2 < ych < a.y + a.h + 2 or b.y - 2 < ych < b.y + b.h + 2:
                continue
            aside = at if ych < a.y else ab
            bside = bt if ych < b.y else bb
            C.append([aside, (a.cx, ych), (b.cx, ych), bside])
            for xa in gx:
                if xa > a.x + a.w + 4 and xa < a.x + a.w + GAP + 4:
                    for xb in gx:
                        if b.x - GAP - 4 < xb < b.x - 4:
                            C.append([ar, (xa, a.cy), (xa, ych), (xb, ych), (xb, b.cy), bl])
                            C.append([aside, (a.cx, ych), (xb, ych), (xb, b.cy), bl])
                    C.append([ar, (xa, a.cy), (xa, ych), (b.cx, ych), bside])
        # dedupe consecutive identical points
        out = []
        for c in C:
            cc = [c[0]]
            for p in c[1:]:
                if abs(p[0] - cc[-1][0]) > 0.1 or abs(p[1] - cc[-1][1]) > 0.1:
                    cc.append(p)
            if len(cc) >= 2:
                out.append(cc)
        return out

    def route(self):
        used = []
        # route forward/simple flows first, loops later
        def prio(fl):
            a, b = self.nodes[fl['s']], self.nodes[fl['t']]
            return (0 if b.col > a.col else 1, a.col)
        for fl in sorted(self.flows, key=prio):
            a, b = self.nodes[fl['s']], self.nodes[fl['t']]
            if fl['pts']:
                pts = fl['pts'](a, b) if callable(fl['pts']) else fl['pts']
            else:
                cands = self._candidates(a, b)
                if fl['via']:
                    cands = [c for c in cands if fl['via'](c, a, b)] or cands
                best = min(cands, key=lambda c: self._score(c, a, b, used))
                pts = best
                fl['score'] = self._score(best, a, b, used)
            fl['wp'] = [(round(x), round(y)) for x, y in pts]
            for i in range(len(pts) - 1):
                used.append((pts[i], pts[i + 1], fl['s'], fl['t']))
        self._used = used

    def _pool(self, pid):
        return next(p for p in self.pools if p['id'] == pid)

    def _route_msg(self, m):
        s, t = m['s'], m['t']
        sp = s if any(p['id'] == s for p in self.pools) else None
        tp = t if any(p['id'] == t for p in self.pools) else None
        if sp and not tp:
            b = self.nodes[t]
            P = self._pool(sp)
            x = b.cx + m['dx']
            if P['y'] < b.y:
                return [(x, P['y'] + P['h']), (x, b.y)]
            return [(x, P['y']), (x, b.y + b.h)]
        if tp and not sp:
            a = self.nodes[s]
            P = self._pool(tp)
            x = a.cx + m['dx']
            if P['y'] < a.y:
                return [(x, a.y), (x, P['y'] + P['h'])]
            return [(x, a.y + a.h), (x, P['y'])]
        a, b = self.nodes[s], self.nodes[t]
        x = a.cx + m['dx']
        if abs(x - b.cx) < 1 or (b.x + 10 < x < b.x + b.w - 10):
            return [(x, a.y if b.y < a.y else a.y + a.h), (x, b.y + b.h if b.y < a.y else b.y)]
        # through the gap above/below a's pool
        pa = self._pool(self.pool_of_lane[a.lane])
        ygap = pa['y'] - POOL_GAP / 2 if b.y < a.y else pa['y'] + pa['h'] + POOL_GAP / 2
        y1 = a.y if b.y < a.y else a.y + a.h
        y2 = b.y + b.h if b.y < a.y else b.y
        return [(x, y1), (x, ygap), (b.cx, ygap), (b.cx, y2)]

    # ---------- labels ----------
    @staticmethod
    def _text_box(text, maxw=130, cw=6.4, lh=14):
        words = (text or '').split()
        lines, cur = [], ''
        for w in words:
            t = (cur + ' ' + w).strip()
            if len(t) * cw > maxw and cur:
                lines.append(cur)
                cur = w
            else:
                cur = t
        if cur:
            lines.append(cur)
        width = min(maxw, max((len(l) for l in lines), default=1) * cw + 6)
        return width, max(1, len(lines)) * lh

    def _place_labels(self):
        """Reserve space for BPMN labels after routing, including in the exported XML."""
        pool = self.pools[0]
        left = pool['x'] + POOL_HDR + LANE_HDR + 2
        right = pool['x'] + pool['w'] - 2
        top = pool['y'] + 2
        bottom = pool['y'] + pool['h'] - 2
        blocked = [n.box(3) for n in self.nodes.values()]
        for lane in self.lane_geo.values():
            y = lane['y']
            blocked.append((left, y - 1, right, y + 1))
        segments = []
        for flow in self.flows:
            points = flow['wp']
            for (x, y), (u, v) in zip(points, points[1:]):
                box = (min(x, u), min(y, v), max(x, u), max(y, v))
                segments.append((flow['id'], box))
                blocked.append((box[0]-2, box[1]-2, box[2]+2, box[3]+2))

        def size(name):
            # bpmn-js centers the text on the DI box and wraps at 90 pixels.
            _, h = self._text_box(name, maxw=90, cw=6.6)
            # A single line can fit even if the approximate metric predicts a wrap.
            return min(98, int(len(name) * 6.6 + 14)), h + 4

        def reserve(key, w, h, options):
            for _, cx, y in sorted(options, key=lambda p: p[0]):
                x, y = round(cx - w/2), round(y)
                if x < left or y < top or x+w > right or y+h > bottom:
                    continue
                if any(x < r and y < b and x+w > l and y+h > t for l,t,r,b in blocked):
                    continue
                blocked.append((x-3,y-3,x+w+3,y+h+3))
                boxes[key] = (x,y,w,h)
                return
            raise ValueError(f'{self.key} {key}: no free position for BPMN label')

        boxes = {}
        for n in self.nodes.values():
            if not n.name or n.typ not in EVENTS | GATEWAYS:
                continue
            w, h = size(n.name)
            options = []
            for pad in (5, 14, 25, 40, 60):
                for dx in (0, -15, 15, -32, 32, -55, 55, -80, 80):
                    cost = pad + abs(dx)
                    options.append((cost + (n.typ in EVENTS)*3, n.cx+dx, n.y-h-pad))
                    options.append((cost + (n.typ in GATEWAYS)*3, n.cx+dx, n.y+n.h+pad))
                for side in (-1,1):
                    for dy in (0, -15, 15, -30, 30):
                        options.append((pad+35+abs(dy), n.cx+side*((n.w+w)/2+pad), n.cy+dy-h/2))
            reserve(n.id, w, h, options)

        def length(f):
            return sum(abs(x-u)+abs(y-v) for (x,y),(u,v) in zip(f['wp'],f['wp'][1:]))

        # Short branches have fewer possible locations. Prefer unshared stretches
        # and keep names close to the arrowhead when the start is shared.
        for f in sorted((f for f in self.flows if f['name']), key=length):
            w, h = size(f['name'])
            options = []
            points = f['wp']
            for i, ((x,y),(u,v)) in enumerate(zip(points,points[1:])):
                vert = x == u
                a, b = (y,v) if vert else (x,u)
                span = h if vert else w
                low, high = sorted((a,b))
                if high-low < 2:
                    continue
                along = [a+(span/2+6)*(1 if b>a else -1), b+(span/2+6)*(1 if a>b else -1), (a+b)/2]
                along.extend(range(round(low)+10,round(high),20))
                for mid in dict.fromkeys(along):
                    if not low <= mid <= high:
                        continue
                    shared = any(fid != f['id'] and
                                 (l == r == x and t <= mid <= bot if vert else t == bot == y and l <= mid <= r)
                                 for fid,(l,t,r,bot) in segments)
                    spill = max(0, span/2+3-min(mid-low,high-mid))
                    base = 500*shared + 2*spill + min(80,(abs(mid-a)+80*i)*.08)
                    for pad in (5, 13, 24, 40, 65, 95):
                        cost = base + 2*pad
                        if vert:
                            options.append((cost,x+w/2+pad,mid-h/2))
                            options.append((cost+1,x-w/2-pad,mid-h/2))
                        else:
                            options.append((cost,mid,y-h-pad))
                            options.append((cost+1,mid,y+pad))
            reserve(f['id'], w, h, options)
        return boxes

    def _msg_label(self, m):
        if not m['name']:
            return None
        w, h = self._text_box(m['name'], maxw=90, cw=6.0)
        if m.get('lab'):
            p = m['wp'][0]
            return (p[0] + m['lab'][0], p[1] + m['lab'][1], w, h)
        p, q = m['wp'][0], m['wp'][1]
        ymid = (p[1] + q[1]) / 2
        bb = [P for P in self.pools if P['id'] in (m['s'], m['t'])]
        if bb:
            P = bb[0]
            n = self.nodes[m['t'] if P['id'] == m['s'] else m['s']]
            ymid = (P['y'] - POOL_GAP / 2) if P['y'] > n.y else (P['y'] + P['h'] + POOL_GAP / 2)
        if m['side'] == 'l':
            return (p[0] - w - 5, ymid - h - 1, w, h)   # upper half of the gap
        return (p[0] + 5, ymid + 1, w, h)                # lower half of the gap

    # ---------- XML ----------
    def to_xml(self, color=True):
        self.layout()
        # message flows depend only on the layout: route them first
        for m in self.msgs:
            m['wp'] = self._route_msg(m)
        # pinned notes are known before routing: let routes avoid them
        self.note_boxes = []
        for nt in self.notes:
            if nt.get('at'):
                w = nt['w']
                h = nt['h'] or self._text_box(nt['text'], maxw=w - 12, cw=6.6)[1] + 12
                lane, col, row = nt['at'][:3]
                xs = nt['at'][3] if len(nt['at']) > 3 else 0
                ln = self.lane_geo[lane]
                cx = self.colx[col] + (self.colw[col] - GAP) / 2 + xs
                cy = ln['y'] + LPAD + row * RH + RH / 2
                self.note_boxes.append((cx - w / 2 - 4, cy - h / 2 - 4, cx + w / 2 + 4, cy + h / 2 + 4))
        self.route()
        labels = self._place_labels()
        self._place_notes()
        k = self.key.split('_')[0]
        L = []
        A = L.append
        A('<?xml version="1.0" encoding="UTF-8"?>')
        A('<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL" '
          'xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI" '
          'xmlns:dc="http://www.omg.org/spec/DD/20100524/DC" '
          'xmlns:di="http://www.omg.org/spec/DD/20100524/DI" '
          'xmlns:bioc="http://bpmn.io/schema/bpmn/biocolor/1.0" '
          'xmlns:color="http://www.omg.org/spec/BPMN/non-normative/color/1.0" '
          'id="Defs_%s" targetNamespace="urn:gap:process" '
          'exporter="GAP build.py" exporterVersion="3.0">' % k)
        A('  <bpmn:collaboration id="Collab_%s">' % k)
        for p in self.pools:
            if p['blackbox']:
                A('    <bpmn:participant id="Part_%s_%s" name=%s />' % (k, p['id'], quoteattr(p['name'])))
            else:
                A('    <bpmn:participant id="Part_%s_%s" name=%s processRef="Proc_%s_%s" />'
                  % (k, p['id'], quoteattr(p['name']), k, p['id']))
        for m in self.msgs:
            A('    <bpmn:messageFlow id="%s"%s sourceRef="%s" targetRef="%s" />'
              % (m['id'], (' name=%s' % quoteattr(m['name'])) if m['name'] else '',
                 self._ref(m['s']), self._ref(m['t'])))
        for nt in self.notes:
            if nt['node'] is None:
                A('    <bpmn:textAnnotation id="%s"><bpmn:text>%s</bpmn:text></bpmn:textAnnotation>'
                  % (nt['id'], escape(nt['text'])))
        A('  </bpmn:collaboration>')
        for p in self.pools:
            if p['blackbox']:
                continue
            A('  <bpmn:process id="Proc_%s_%s" name=%s isExecutable="false">'
              % (k, p['id'], quoteattr(p['name'])))
            A('    <bpmn:laneSet id="LaneSet_%s_%s">' % (k, p['id']))
            for ln in p['lanes']:
                A('      <bpmn:lane id="Lane_%s_%s" name=%s>' % (k, ln['id'], quoteattr(ln['name'])))
                for nid in self.order:
                    if self.nodes[nid].lane == ln['id']:
                        A('        <bpmn:flowNodeRef>%s</bpmn:flowNodeRef>' % nid)
                A('      </bpmn:lane>')
            A('    </bpmn:laneSet>')
            lanes = {ln['id'] for ln in p['lanes']}
            for nid in self.order:
                n = self.nodes[nid]
                if n.lane not in lanes:
                    continue
                attrs = 'id="%s" name=%s' % (n.id, quoteattr(n.name or ''))
                if n.typ == 'callActivity' and getattr(n, 'called', None):
                    attrs += ' calledElement="%s"' % n.called
                if n.typ == 'boundaryEvent':
                    attrs += ' cancelActivity="%s" attachedToRef="%s"' % (
                        'true' if n.interrupting else 'false', n.attached)
                A('    <bpmn:%s %s>' % (n.typ, attrs))
                for fid in n.inc:
                    A('      <bpmn:incoming>%s</bpmn:incoming>' % fid)
                for fid in n.out:
                    A('      <bpmn:outgoing>%s</bpmn:outgoing>' % fid)
                if n.ev:
                    A('      <bpmn:%s id="EvDef_%s" />' % (EVDEF[n.ev], n.id))
                A('    </bpmn:%s>' % n.typ)
            for fl in self.flows:
                if self.nodes[fl['s']].lane in lanes:
                    A('    <bpmn:sequenceFlow id="%s"%s sourceRef="%s" targetRef="%s" />'
                      % (fl['id'], (' name=%s' % quoteattr(fl['name'])) if fl['name'] else '',
                         fl['s'], fl['t']))
            for nt in self.notes:
                if nt['node'] is not None and self.nodes[nt['node']].lane in lanes:
                    A('    <bpmn:textAnnotation id="%s"><bpmn:text>%s</bpmn:text></bpmn:textAnnotation>'
                      % (nt['id'], escape(nt['text'])))
                    if nt['assoc']:
                        A('    <bpmn:association id="Assoc_%s" associationDirection="None" '
                          'sourceRef="%s" targetRef="%s" />' % (nt['id'], nt['node'], nt['id']))
            A('  </bpmn:process>')
        # ---- DI ----
        A('  <bpmndi:BPMNDiagram id="Diag_%s" name=%s>' % (k, quoteattr(self.title)))
        A('    <bpmndi:BPMNPlane id="Plane_%s" bpmnElement="Collab_%s">' % (k, k))
        for p in self.pools:
            A('      <bpmndi:BPMNShape id="Part_%s_%s_di" bpmnElement="Part_%s_%s" isHorizontal="true">'
              % (k, p['id'], k, p['id']))
            A('        <dc:Bounds x="%d" y="%d" width="%d" height="%d" />' % (p['x'], p['y'], p['w'], p['h']))
            A('      </bpmndi:BPMNShape>')
            for ln in p['lanes']:
                A('      <bpmndi:BPMNShape id="Lane_%s_%s_di" bpmnElement="Lane_%s_%s" isHorizontal="true">'
                  % (k, ln['id'], k, ln['id']))
                A('        <dc:Bounds x="%d" y="%d" width="%d" height="%d" />'
                  % (ln['x'], ln['y'], ln['w'], ln['h']))
                A('      </bpmndi:BPMNShape>')
        for nid in self.order:
            n = self.nodes[nid]
            extra = ''
            if n.typ == 'exclusiveGateway':
                extra = ' isMarkerVisible="true"'
            if n.st and color:
                fill, stroke = STATUS[n.st]
                extra += (' bioc:stroke="%s" bioc:fill="%s" color:background-color="%s" color:border-color="%s"'
                          % (stroke, fill, fill, stroke))
            A('      <bpmndi:BPMNShape id="%s_di" bpmnElement="%s"%s>' % (n.id, n.id, extra))
            A('        <dc:Bounds x="%d" y="%d" width="%d" height="%d" />' % (round(n.x), round(n.y), n.w, n.h))
            if n.typ in EVENTS or n.typ in GATEWAYS:
                lb = labels.get(n.id)
                if lb:
                    A('        <bpmndi:BPMNLabel><dc:Bounds x="%d" y="%d" width="%d" height="%d" /></bpmndi:BPMNLabel>'
                      % tuple(round(v) for v in lb))
            A('      </bpmndi:BPMNShape>')
        for fl in self.flows:
            A('      <bpmndi:BPMNEdge id="%s_di" bpmnElement="%s">' % (fl['id'], fl['id']))
            for x, y in fl['wp']:
                A('        <di:waypoint x="%d" y="%d" />' % (x, y))
            lb = labels.get(fl['id'])
            if lb:
                A('        <bpmndi:BPMNLabel><dc:Bounds x="%d" y="%d" width="%d" height="%d" /></bpmndi:BPMNLabel>'
                  % tuple(round(v) for v in lb))
            A('      </bpmndi:BPMNEdge>')
        for m in self.msgs:
            A('      <bpmndi:BPMNEdge id="%s_di" bpmnElement="%s">' % (m['id'], m['id']))
            for x, y in m['wp']:
                A('        <di:waypoint x="%d" y="%d" />' % (round(x), round(y)))
            lb = self._msg_label(m)
            if lb:
                A('        <bpmndi:BPMNLabel><dc:Bounds x="%d" y="%d" width="%d" height="%d" /></bpmndi:BPMNLabel>'
                  % tuple(round(v) for v in lb))
            A('      </bpmndi:BPMNEdge>')
        for nt in self.notes:
            A('      <bpmndi:BPMNShape id="%s_di" bpmnElement="%s">' % (nt['id'], nt['id']))
            A('        <dc:Bounds x="%d" y="%d" width="%d" height="%d" />'
              % (round(nt['x']), round(nt['y']), nt['w'], nt['h']))
            A('      </bpmndi:BPMNShape>')
            if nt['node'] is not None and nt['assoc']:
                n = self.nodes[nt['node']]
                (ax, ay), (bx, by) = self._assoc(n, nt)
                A('      <bpmndi:BPMNEdge id="Assoc_%s_di" bpmnElement="Assoc_%s">' % (nt['id'], nt['id']))
                A('        <di:waypoint x="%d" y="%d" />' % (round(ax), round(ay)))
                A('        <di:waypoint x="%d" y="%d" />' % (round(bx), round(by)))
                A('      </bpmndi:BPMNEdge>')
        A('    </bpmndi:BPMNPlane>')
        A('  </bpmndi:BPMNDiagram>')
        A('</bpmn:definitions>')
        return '\n'.join(L) + '\n'

    def _place_notes(self):
        node_boxes = [(n.id, n.box(10)) for n in self.nodes.values()]
        # rough boxes for external labels of events / gateways (drawn below or above)
        lab_boxes = []
        for n in self.nodes.values():
            if (n.typ in EVENTS or n.typ in GATEWAYS) and n.name:
                lab_boxes.append((n.cx - 60, n.y + n.h + 2, n.cx + 60, n.y + n.h + 40))
                lab_boxes.append((n.cx - 60, n.y - 40, n.cx + 60, n.y - 2))
        bounds = []
        for ln in self.lane_geo.values():
            bounds.append(ln['y'])
            bounds.append(ln['y'] + ln['h'])
        msg_lines = []
        for m in self.msgs:
            for i in range(len(m['wp']) - 1):
                msg_lines.append((m['wp'][i], m['wp'][i + 1]))
        for fl in self.flows:
            for i in range(len(fl['wp']) - 1):
                msg_lines.append((fl['wp'][i], fl['wp'][i + 1]))
        placed = []

        def overlap(a, b):
            return a[0] < b[2] and a[2] > b[0] and a[1] < b[3] and a[3] > b[1]

        for nt in self.notes:
            w = nt['w']
            h = nt['h'] or self._text_box(nt['text'], maxw=w - 12, cw=6.6)[1] + 12
            nt['h'] = h
            if nt.get('at'):
                lane, col, row = nt['at'][:3]
                xs = nt['at'][3] if len(nt['at']) > 3 else 0
                ln = self.lane_geo[lane]
                cx = self.colx[col] + (self.colw[col] - GAP) / 2 + xs
                cy = ln['y'] + LPAD + row * RH + RH / 2
                nt['x'], nt['y'] = cx - w / 2, cy - h / 2
                placed.append((nt['x'], nt['y'], nt['x'] + w, nt['y'] + h))
                continue
            if nt['node'] is None:
                nt['x'], nt['y'] = X0 + nt['dx'], Y0 + nt['dy']
                placed.append((nt['x'], nt['y'], nt['x'] + w, nt['y'] + h))
                continue
            n = self.nodes[nt['node']]
            ln = self.lane_geo[n.lane]
            P = self._pool(ln['pool'])
            xmin, xmax = ln['x'] + LANE_HDR + 4, P['x'] + P['w'] - 4
            ymin, ymax = P['y'] + 4, P['y'] + P['h'] - 4
            cands = []
            for sx in (0, -0.35, 0.35, -0.7, 0.7):
                cands.append((n.cx - w / 2 + sx * w, n.y - h - 24))          # above
                cands.append((n.cx - w / 2 + sx * w, n.y + n.h + 28))        # below
            for sy in (0, -0.6, 0.6, -1.2, 1.2):
                cands.append((n.x + n.w + 26, n.cy - h / 2 + sy * h))        # right
                cands.append((n.x - w - 26, n.cy - h / 2 + sy * h))          # left
            if nt['dx'] or nt['dy'] != -110:
                cands.insert(0, (n.cx + nt['dx'] - w / 2, n.y + nt['dy']))

            def score(c):
                x, y = c
                bx = (x, y, x + w, y + h)
                sc = 0
                if x < xmin or x + w > xmax or y < ymin or y + h > ymax:
                    sc += 20000
                for nid, nb in node_boxes:
                    if overlap(bx, nb):
                        sc += 10000
                for pb in placed:
                    if overlap(bx, (pb[0] - 8, pb[1] - 8, pb[2] + 8, pb[3] + 8)):
                        sc += 10000
                for lb in lab_boxes:
                    if overlap(bx, lb):
                        sc += 1500
                for yb in bounds:
                    if y - 6 < yb < y + h + 6:
                        sc += 2500
                for p, q in msg_lines:
                    if self._seg_hits(p, q, (x - 6, y - 6, x + w + 6, y + h + 6)):
                        sc += 3000
                sc += (abs(x + w / 2 - n.cx) + abs(y + h / 2 - n.cy)) / 10
                return sc
            best = min(cands, key=score)
            nt['x'], nt['y'] = best
            nt['score'] = score(best)
            placed.append((best[0], best[1], best[0] + w, best[1] + h))
        self.note_boxes = [(b[0] - 4, b[1] - 4, b[2] + 4, b[3] + 4) for b in placed]

    def _assoc(self, n, nt):
        x1, y1, x2, y2 = nt['x'], nt['y'], nt['x'] + nt['w'], nt['y'] + nt['h']
        if y2 <= n.y:
            return (n.cx, n.y), (min(max(n.cx, x1 + 12), x2 - 12), y2)
        if y1 >= n.y + n.h:
            return (n.cx, n.y + n.h), (min(max(n.cx, x1 + 12), x2 - 12), y1)
        yy = min(max(n.cy, y1 + 8), y2 - 8)
        if x1 >= n.x + n.w:
            return (n.x + n.w, n.cy), (x1, yy)
        return (n.x, n.cy), (x2, yy)

    def _ref(self, x):
        k = self.key.split('_')[0]
        if any(p['id'] == x for p in self.pools):
            return 'Part_%s_%s' % (k, x)
        return x

    # ---------- checks ----------
    def check(self):
        """Structural lint: returns list of problems."""
        probs = []
        for n in self.nodes.values():
            if n.typ == 'startEvent' and n.inc:
                probs.append('%s: start event has incoming' % n.id)
            if n.typ == 'endEvent' and n.out:
                probs.append('%s: end event has outgoing' % n.id)
            if n.typ not in ('startEvent', 'boundaryEvent') and not n.inc:
                probs.append('%s: no incoming flow' % n.id)
            if n.typ != 'endEvent' and not n.out:
                probs.append('%s: dead end (no outgoing)' % n.id)
            if n.typ not in GATEWAYS and len(n.out) > 1:
                probs.append('%s: implicit split (%d outgoing)' % (n.id, len(n.out)))
            if n.typ not in GATEWAYS and len(n.inc) > 1:
                probs.append('%s: implicit merge (%d incoming)' % (n.id, len(n.inc)))
            if n.typ == 'exclusiveGateway' and len(n.out) > 1:
                for fid in n.out:
                    fl = next(f for f in self.flows if f['id'] == fid)
                    if not fl['name']:
                        probs.append('%s: unlabeled XOR branch %s' % (n.id, fid))
            if n.typ in GATEWAYS and len(n.inc) > 1 and len(n.out) > 1:
                probs.append('%s: gateway both merges and splits' % n.id)
        for nt in self.notes:
            if nt.get('score', 0) >= 1500:
                probs.append('%s (%s): note placement score %.0f' % (nt['id'], nt['node'], nt['score']))
        for fl in self.flows:
            a, b = self.nodes[fl['s']], self.nodes[fl['t']]
            if self.pool_of_lane[a.lane] != self.pool_of_lane[b.lane]:
                probs.append('%s: sequence flow crosses pools' % fl['id'])
            if fl.get('score', 0) >= 5000:
                probs.append('%s: route %s->%s collides (score %.0f)' % (fl['id'], fl['s'], fl['t'], fl['score']))
        for m in self.msgs:
            pa = m['s'] if any(p['id'] == m['s'] for p in self.pools) else self.pool_of_lane[self.nodes[m['s']].lane]
            pb = m['t'] if any(p['id'] == m['t'] for p in self.pools) else self.pool_of_lane[self.nodes[m['t']].lane]
            if pa == pb:
                probs.append('%s: message flow inside one pool' % m['id'])
            # message flows must not pass through other nodes
            for i in range(len(m['wp']) - 1):
                for n in self.nodes.values():
                    if n.id in (m['s'], m['t']):
                        continue
                    if self._seg_hits(m['wp'][i], m['wp'][i + 1], n.box(4)):
                        probs.append('%s: message flow crosses %s' % (m['id'], n.id))
        return probs
