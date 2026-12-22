import unittest
from . import phan_cong
from .khoi_dau import profile

P = dict(person="P", projects=["A"], skills=["KT"], level=2, block="K1",
         load=0, backlog=0, capacity=40)
A = dict(skill=.75, assessed_at="2026-01-01")
J = dict(job="J", project="A", required=["KT"], kind=1, phase=1, complexity=2,
         subtasks=2, estimate=8, days=3, start="2026-02-01", min_skill=.75, pairs={"P": A})
R = dict(job="X", person="Q", kind=1, level=2, skill=.75, start="2026-01-01",
         end="2026-01-03", hours=12, estimate=8, late=1)


class MethodC(unittest.TestCase):
    def test_first_day(self):
        f, m = profile(J, P, A, [R, dict(R, job="Y", level=3, late=0)])
        self.assertEqual((f["experience"], f["ratio"], f["ontime"]), (0, 1.5, 0))
        self.assertEqual(m["source"], "kind_level_skill")

    def test_progress(self):
        for n in (1, 5, 10, 30):
            rows = [dict(R, job=str(i), person="P", hours=8, late=0) for i in range(n)]
            f, m = profile(J, P, A, [R] + rows)
            self.assertAlmostEqual(f["ontime"], n / (n + 10))
            self.assertAlmostEqual(f["ratio"], 1.5 - .5 * n / (n + 10))
            self.assertEqual(m["peers"], 1)

    def test_no_leak(self):
        rows = [dict(R, **x) for x in (dict(end=J["start"]), dict(end=None),
                dict(end="2026-03-01"), dict(kind=2), dict(job="J"))]
        f, m = profile(J, P, A, rows)
        self.assertEqual((m["source"], f["ratio"], f["ontime"]), ("default", 1, .5))

    def test_missing_hours(self):
        f, m = profile(J, P, A, [R, dict(R, job="Y", person="P", hours=None, late=0)])
        self.assertEqual(m["ratio"]["weight"], 0)
        self.assertAlmostEqual(f["ontime"], 1/11)

    def test_controls(self):
        for a in ({}, dict(A, skill=.5), dict(A, assessed_at=J["start"])):
            self.assertIsNone(profile(J, P, a, []))
        with self.assertRaises(ValueError):
            profile(J, P, A, [R, R])
        with self.assertRaises(ValueError):
            profile(J, P, A, [], 0)

    def test_integration(self):
        cfg = dict(method="C", history=[R])
        row = phan_cong([J], [P], cfg)[0]
        self.assertTrue(row["review_required"])
        self.assertEqual(row["person"], "P")
        for x in (dict(skills=[]), dict(capacity=0), dict(projects=[])):
            self.assertIsNone(phan_cong([J], [dict(P, **x)], cfg)[0]["person"])
        self.assertNotIn("method_c", phan_cong([J], [P], {})[0])
