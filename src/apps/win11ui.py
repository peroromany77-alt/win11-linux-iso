"""Shared Windows 11 look for the Win11 Linux apps (PyQt5), light and dark."""
import configparser
import os
import string

from PyQt5 import QtCore, QtGui, QtWidgets

DARK = dict(
    bg="#202020", base="#191919", alt="#1d1d1d", card="#2b2b2b", cardhover="#323232", border="#1f1f1f",
    line="#3a3a3a", text="#ffffff", sub="#b8b8b8", disabled="#6e6e6e", hover="#383838", pressed="#2f2f2f",
    input="#2d2d2d", inputline="#3f3f3f", menu="#2c2c2c", menuline="#454545", menusel="#3d3d3d",
    selected="#37505f", accent="#4cc2ff", accenthover="#63cbff", accenttext="#000000", scroll="#555555",
    tab="#2b2b2b", heat="76,194,255",
)
LIGHT = dict(
    bg="#f3f3f3", base="#fbfbfb", alt="#f7f7f7", card="#fbfbfb", cardhover="#f6f6f6", border="#e5e5e5",
    line="#e0e0e0", text="#1b1b1b", sub="#5f5f5f", disabled="#a0a0a0", hover="#e9e9e9", pressed="#e2e2e2",
    input="#ffffff", inputline="#d6d6d6", menu="#f9f9f9", menuline="#dddddd", menusel="#ececec",
    selected="#cce8ff", accent="#005fb8", accenthover="#1975c5", accenttext="#ffffff", scroll="#bdbdbd",
    tab="#fbfbfb", heat="0,120,215",
)

C = dict(DARK)

TEMPLATE = string.Template("""
QWidget { background: $bg; color: $text; font-size: 10pt; }
QLabel, QCheckBox, QRadioButton { background: transparent; }
QMainWindow, QDialog { background: $bg; }
QToolButton, QPushButton {
  background: transparent; border: 1px solid transparent; border-radius: 5px; padding: 5px 10px; }
QToolButton:hover, QPushButton:hover { background: $hover; }
QToolButton:pressed, QPushButton:pressed { background: $pressed; }
QToolButton:disabled, QPushButton:disabled { color: $disabled; }
QToolButton::menu-indicator { image: none; }
QDialog QPushButton { background: $input; border: 1px solid $inputline; min-width: 76px; }
QPushButton#accent { background: $accent; color: $accenttext; border: 1px solid $accent; }
QPushButton#accent:hover { background: $accenthover; }
QPushButton#accent:disabled { background: $inputline; color: $disabled; border-color: $inputline; }
QPushButton#card { background: $card; border: 1px solid $line; border-radius: 6px; text-align: left; }
QPushButton#card:hover { background: $cardhover; }
QLineEdit, QComboBox, QSpinBox {
  background: $input; border: 1px solid $inputline; border-radius: 5px; padding: 5px 8px;
  selection-background-color: #0067c0; selection-color: #ffffff; }
QLineEdit:focus { border-bottom: 2px solid $accent; }
QComboBox QAbstractItemView { background: $menu; border: 1px solid $menuline; selection-background-color: $menusel; selection-color: $text; }
QTreeView, QListView, QTableWidget, QTreeWidget, QListWidget, QTextEdit, QPlainTextEdit {
  background: $base; border: none; outline: none; alternate-background-color: $alt; }
QTreeView::item, QListView::item, QTreeWidget::item, QListWidget::item { padding: 3px; border-radius: 4px; }
QTreeView::item:hover, QListView::item:hover, QTreeWidget::item:hover, QListWidget::item:hover { background: $hover; color: $text; }
QTreeView::item:selected, QListView::item:selected, QTreeWidget::item:selected,
QListWidget::item:selected, QTableWidget::item:selected { background: $selected; color: $text; }
QHeaderView::section { background: $base; color: $sub; border: none; border-right: 1px solid $line; padding: 5px 8px; }
QMenu { background: $menu; border: 1px solid $menuline; border-radius: 8px; padding: 5px; }
QMenu::item { padding: 6px 28px 6px 12px; border-radius: 4px; background: transparent; }
QMenu::item:selected { background: $menusel; }
QMenu::item:disabled { color: $disabled; }
QMenu::separator { height: 1px; background: $menuline; margin: 4px 8px; }
QTabBar { background: transparent; }
QTabBar::tab { background: transparent; padding: 7px 14px; border-top-left-radius: 8px; border-top-right-radius: 8px; min-width: 130px; }
QTabBar::tab:selected { background: $tab; }
QTabBar::tab:hover:!selected { background: $hover; }
QFrame#card { background: $card; border: 1px solid $line; border-radius: 7px; }
QFrame#card QWidget { background: transparent; }
QFrame#card QComboBox { background: $input; }
QFrame#card QPushButton { background: $input; border: 1px solid $inputline; }
QFrame#card QPushButton:hover { background: $hover; }
QFrame#card QPushButton#accent { background: $accent; border-color: $accent; color: $accenttext; }
QFrame#card:hover { background: $cardhover; }
QLabel#sub, QLabel[sub="true"] { color: $sub; }
QScrollArea { border: none; }
QScrollBar:vertical { background: transparent; width: 10px; margin: 0; }
QScrollBar:horizontal { background: transparent; height: 10px; margin: 0; }
QScrollBar::handle { background: $scroll; border-radius: 4px; min-height: 28px; min-width: 28px; }
QScrollBar::add-line, QScrollBar::sub-line, QScrollBar::add-page, QScrollBar::sub-page { background: none; border: none; width: 0; height: 0; }
QProgressBar { background: $line; border: none; border-radius: 3px; max-height: 6px; text-align: center; }
QProgressBar::chunk { background: $accent; border-radius: 3px; }
QSlider { background: transparent; }
QSlider::groove:horizontal { height: 4px; background: $scroll; border-radius: 2px; }
QSlider::sub-page:horizontal { background: $accent; border-radius: 2px; }
QSlider::handle:horizontal { width: 16px; height: 16px; margin: -6px 0; border-radius: 8px; background: $accent; }
QToolTip { background: $menu; color: $text; border: 1px solid $menuline; }
QSplitter::handle { background: $line; width: 1px; }
""")


def is_dark():
    """Read the colour scheme chosen in Settings > Personalization."""
    home = os.environ.get("XDG_CONFIG_HOME", os.path.expanduser("~/.config"))
    for path in (os.path.join(home, "kdeglobals"), "/etc/xdg/kdeglobals"):
        c = configparser.RawConfigParser(strict=False, interpolation=None)
        try:
            c.read(path)
            scheme = c.get("General", "ColorScheme")
        except (configparser.Error, OSError, UnicodeError):
            continue
        return "light" not in scheme.lower()
    return True


def apply(a):
    """(Re)apply the palette and style sheet for the current light / dark mode."""
    dark = is_dark()
    C.clear()
    C.update(DARK if dark else LIGHT)
    pal = QtGui.QPalette()
    for role, col in (
        (pal.Window, C["bg"]), (pal.WindowText, C["text"]), (pal.Base, C["base"]),
        (pal.AlternateBase, C["alt"]), (pal.Text, C["text"]), (pal.Button, C["input"]),
        (pal.ButtonText, C["text"]), (pal.Highlight, "#0067c0"), (pal.HighlightedText, "#ffffff"),
        (pal.ToolTipBase, C["menu"]), (pal.ToolTipText, C["text"]), (pal.Link, C["accent"]),
    ):
        pal.setColor(role, QtGui.QColor(col))
    a.setPalette(pal)
    a.setStyleSheet(TEMPLATE.substitute(C))
    QtGui.QIcon.setThemeName("Win11-dark" if dark else "Win11")


def app(argv, name, desktop_file=None):
    QtWidgets.QApplication.setAttribute(QtCore.Qt.AA_EnableHighDpiScaling, True)
    QtWidgets.QApplication.setAttribute(QtCore.Qt.AA_UseHighDpiPixmaps, True)
    a = QtWidgets.QApplication(argv)
    a.setApplicationName(name)
    if desktop_file:
        a.setDesktopFileName(desktop_file)
    a.setStyle("Fusion")
    if "/usr/share/icons" not in QtGui.QIcon.themeSearchPaths():
        QtGui.QIcon.setThemeSearchPaths(QtGui.QIcon.themeSearchPaths() + ["/usr/share/icons"])
    apply(a)
    return a


def icon(*names):
    for n in names:
        i = QtGui.QIcon.fromTheme(n)
        if not i.isNull():
            return i
    return QtWidgets.QApplication.style().standardIcon(QtWidgets.QStyle.SP_FileIcon)


def color_icon(*names):
    """Full colour icon (yellow folders, drives, apps) even at small sizes."""
    for n in names:
        for group in ("places", "devices", "apps", "preferences", "categories"):
            for sub in ("scalable", "32", "48"):
                p = "/usr/share/icons/Win11/%s/%s/%s.svg" % (group, sub, n)
                if os.path.exists(p):
                    return QtGui.QIcon(p)
    return icon(*names)


def human(n):
    n = float(n)
    for u in ("B", "KB", "MB", "GB", "TB"):
        if n < 1024 or u == "TB":
            return ("%d %s" % (n, u)) if u == "B" else ("%.1f %s" % (n, u))
        n /= 1024


def spawn(cmd, cwd=None):
    """Start a program detached from this window. Returns False if it could not start."""
    ok = QtCore.QProcess.startDetached(cmd[0], cmd[1:], cwd or os.path.expanduser("~"))
    return ok[0] if isinstance(ok, tuple) else ok
