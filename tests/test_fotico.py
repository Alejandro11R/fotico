"""Settings and commands. The card itself is tested in card.sh. Run with: python3 -m unittest discover -s tests"""
import importlib.machinery, importlib.util, json, os, sys, tempfile, unittest
from pathlib import Path

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parent.parent


class Settings(unittest.TestCase):
    def setUp(self):
        t = tempfile.TemporaryDirectory(); self.addCleanup(t.cleanup); self.d = Path(t.name); (self.d / "bin").mkdir()
        old = dict(os.environ); self.addCleanup(lambda: (os.environ.clear(), os.environ.update(old)))
        os.environ.clear(); os.environ.update(HOME=str(self.d), XDG_CONFIG_HOME=str(self.d / "cfg"), PATH=str(self.d / "bin"))
        l = importlib.machinery.SourceFileLoader("fotico", str(ROOT / "fotico"))
        self.m = importlib.util.module_from_spec(importlib.util.spec_from_loader("fotico", l)); l.exec_module(self.m)

    def config(self, s): self.m.CFG.parent.mkdir(parents=True, exist_ok=True); self.m.CFG.write_text(s); return self.m.settings()
    def program(self, name, text="exit 0"): p = self.d / "bin" / name; p.write_text("#!/bin/sh\n" + text + "\n"); p.chmod(0o755)

    def test_example_matches_defaults(self): self.assertEqual(self.config((ROOT / "config.example.toml").read_text()), self.m.DEFAULTS)

    def test_mistakes_are_explained(self):
        for s, why in (("x = 1", "unknown setting: x"), ("[colors]\nx = 1", "colors.x"), ("corner = 'middle'", "bottom-right"), ("buttons = ['share']", "unknown button: share"),
                       ("size = 'big'", "wrong kind"), ("seconds = -1", "wrong kind"), ("size = 5", "80 to 1000"), ("copy = 1", "wrong kind"), ("colors = 3", "wrong kind"),
                       ("[colors]\ntext = 'red'", "#1f1c28"), ("[colors]\nopacity = 2", "0 to 1"), ("[commands]\nedit = [1]", "list of texts"), ("a = = 1", "config.toml")):
            with self.assertRaises(self.m.Trouble, msg=s) as e: self.config(s)
            self.assertIn(why, str(e.exception))

    def test_colours_from_a_theme(self):
        f = self.d / "colors.json"; s = f"[colors]\nfrom = '{f}'"
        f.write_text(json.dumps({"special": {"background": "#010203", "foreground": "#f0f0f0"}})); c = self.config(s)["colors"]     # pywal
        self.assertEqual((c["background"], c["text"]), ("#010203", "#f0f0f0"))
        f.write_text(json.dumps({"background": "#111111", "text": "nope"})); c = self.config(s)["colors"]
        self.assertEqual((c["background"], c["text"]), ("#111111", self.m.DEFAULTS["colors"]["text"]))
        for bad in ("{", "[1]", '{"special": 3}'): f.write_text(bad); self.assertEqual(self.config(s)["colors"]["background"], self.m.DEFAULTS["colors"]["background"])

    def test_programs_found(self):
        c = self.m.commands(self.m.settings()); self.assertEqual((c["edit"], c["phone"], c["copy"]), (["xdg-open"], [], []))
        self.program("swappy"); self.program("wl-copy"); self.program("flatpak"); c = self.m.commands(self.m.settings())
        self.assertEqual(c["edit"], ["swappy", "-f"]); self.assertEqual(c["phone"][-3:], ["@@", "{}", "@@"]); self.assertTrue(c["copy"])
        self.program("satty"); self.program("localsend"); c = self.m.commands(self.m.settings()); self.assertEqual((c["edit"], c["phone"]), (["satty", "-f"], ["localsend"]))
        self.assertEqual(self.m.commands(self.config("[commands]\nedit = ['gimp']"))["edit"], ["gimp"])

    def test_which_screen(self):
        self.assertEqual(self.m.screen(), "")
        self.program("niri", """echo '{"name": "eDP-1"}'"""); os.environ["NIRI_SOCKET"] = "x"; self.assertEqual(self.m.screen(), "eDP-1")
        self.program("swaymsg", """echo '[{"name": "A", "focused": false}, {"name": "B", "focused": true}]'"""); os.environ["SWAYSOCK"] = "x"; self.assertEqual(self.m.screen(), "B")
        self.program("hyprctl", """echo '[{"name": "C", "focused": true}]'"""); os.environ["HYPRLAND_INSTANCE_SIGNATURE"] = "x"; self.assertEqual(self.m.screen(), "C")
        self.program("hyprctl", "echo broken"); self.assertEqual(self.m.screen(), "")

    def test_which_window(self):
        with self.assertRaises(self.m.Trouble): self.m.window()
        os.environ["SWAYSOCK"] = "x"; r = {"x": 5, "y": 6, "width": 70, "height": 80}
        self.program("swaymsg", "echo '%s'" % json.dumps({"nodes": [{"type": "con", "focused": True, "pid": 9, "rect": r, "nodes": []}]})); self.assertEqual(self.m.window(), "5,6 70x80")
        os.environ["HYPRLAND_INSTANCE_SIGNATURE"] = "x"; self.program("hyprctl", """echo '{"at": [-10, 20], "size": [300, 400]}'"""); self.assertEqual(self.m.window(), "-10,20 300x400")
        self.program("hyprctl", "echo '{}'")
        with self.assertRaises(self.m.Trouble): self.m.window()


if __name__ == "__main__": unittest.main()
