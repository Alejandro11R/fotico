"""A window that prints the file dropped on it, for card.sh."""
import gi
gi.require_version("Gtk", "4.0"); gi.require_version("Gdk", "4.0")
from gi.repository import Gdk, GLib, Gtk

w = Gtk.Window(title="drop"); t = Gtk.DropTarget.new(Gdk.FileList, Gdk.DragAction.COPY)
t.connect("drop", lambda _t, v, x, y: print("GOT", *(f.get_path() for f in v.get_files()), flush=True) or True)
w.add_controller(t); w.set_default_size(1000, 600); w.connect("map", lambda *_: print("READY", flush=True)); w.present()
GLib.MainLoop().run()
