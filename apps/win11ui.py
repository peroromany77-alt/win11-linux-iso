"""Shared Windows 11 look for the Win11 Linux apps (PyQt5)."""
import os
from PyQt5 import QtCore, QtGui, QtWidgets

ACCENT = "#4cc2ff"

QSS = """
QWidget { background: #202020; color: #ffffff; font-size: 10pt; }
QMainWindow, QDialog { background: #202020; }
QToolButton, QPushButton {
  background: transparent; border: 1px solid transparent; border-radius: 5px; padding: 5px 10px; }
QToolButton:hover, QPushButton:hover { background: #383838; }
QToolButton:pressed, QPushButton:pressed { background: #2f2f2f; }
QToolButton:disabled, QPushButton:disabled { color: #6e6e6e; }
QToolButton::menu-indicator { image: none; }
QDialog QPushButton { background: #2d2d2d; border: 1px solid #3f3f3f; min-width: 76px; }
QPushButton#accent { background: #4cc2ff; color: #000000; border: 1px solid #4cc2ff; }
QPushButton#accent:hover { background: #63cbff; }
QPushButton#accent:disabled { background: #3a5968; color: #9aa; border-color: #3a5968; }
QLineEdit, QComboBox, QSpinBox {
  background: #2d2d2d; border: 1px solid #3f3f3f; border-radius: 5px; padding: 5px 8px;
  selection-background-color: #0067c0; }
QLineEdit:focus { border-bottom: 2px solid #4cc2ff; }
QTreeView, QListView, QTableWidget, QTreeWidget, QListWidget, QTextEdit, QPlainTextEdit {
  background: #191919; border: none; outline: none; alternate-background-color: #1d1d1d; }
QTreeView::item, QListView::item, QTreeWidget::item, QListWidget::item { padding: 3px; border-radius: 4px; }
QTreeView::item:hover, QListView::item:hover, QTreeWidget::item:hover, QListWidget::item:hover { background: #2d2d2d; }
QTreeView::item:selected, QListView::item:selected, QTreeWidget::item:selected,
QListWidget::item:selected, QTableWidget::item:selected { background: #37505f; color: #ffffff; }
QHeaderView::section { background: #191919; color: #c8c8c8; border: none; border-right: 1px solid #303030; padding: 5px 8px; }
QMenu { background: #2c2c2c; border: 1px solid #454545; border-radius: 8px; padding: 5px; }
QMenu::item { padding: 6px 28px 6px 12px; border-radius: 4px; }
QMenu::item:selected { background: #3d3d3d; }
QMenu::item:disabled { color: #6e6e6e; }
QMenu::separator { height: 1px; background: #454545; margin: 4px 8px; }
QTabWidget::pane { border: none; }
QTabBar::tab { background: transparent; padding: 7px 14px; border-top-left-radius: 8px; border-top-right-radius: 8px; min-width: 90px; }
QTabBar::tab:selected { background: #2b2b2b; }
QTabBar::tab:hover:!selected { background: #262626; }

QScrollBar:vertical { background: transparent; width: 10px; margin: 0; }
QScrollBar:horizontal { background: transparent; height: 10px; margin: 0; }
QScrollBar::handle { background: #555555; border-radius: 4px; min-height: 28px; min-width: 28px; }
QScrollBar::add-line, QScrollBar::sub-line, QScrollBar::add-page, QScrollBar::sub-page { background: none; border: none; width: 0; height: 0; }
QProgressBar { background: #3a3a3a; border: none; border-radius: 3px; max-height: 6px; text-align: center; }
QProgressBar::chunk { background: #4cc2ff; border-radius: 3px; }
QToolTip { background: #2c2c2c; color: #ffffff; border: 1px solid #454545; }
QSplitter::handle { background: #2a2a2a; width: 1px; }
"""


def app(argv, name, desktop_file=None):
    QtWidgets.QApplication.setAttribute(QtCore.Qt.AA_EnableHighDpiScaling, True)
    a = QtWidgets.QApplication(argv)
    a.setApplicationName(name)
    if desktop_file:
        a.setDesktopFileName(desktop_file)
    a.setStyle("Fusion")
    pal = QtGui.QPalette()
    for role, col in (
        (pal.Window, "#202020"), (pal.WindowText, "#ffffff"), (pal.Base, "#191919"),
        (pal.AlternateBase, "#1d1d1d"), (pal.Text, "#ffffff"), (pal.Button, "#2d2d2d"),
        (pal.ButtonText, "#ffffff"), (pal.Highlight, "#0067c0"), (pal.HighlightedText, "#ffffff"),
        (pal.ToolTipBase, "#2c2c2c"), (pal.ToolTipText, "#ffffff"), (pal.Link, ACCENT),
    ):
        pal.setColor(role, QtGui.QColor(col))
    a.setPalette(pal)
    a.setStyleSheet(QSS)
    if "/usr/share/icons" not in QtGui.QIcon.themeSearchPaths():
        QtGui.QIcon.setThemeSearchPaths(QtGui.QIcon.themeSearchPaths() + ["/usr/share/icons"])
    if not QtGui.QIcon.themeName() or QtGui.QIcon.themeName() == "hicolor":
        QtGui.QIcon.setThemeName("Win11-dark")
    return a


def icon(*names):
    for n in names:
        i = QtGui.QIcon.fromTheme(n)
        if not i.isNull():
            return i
    return QtWidgets.QApplication.style().standardIcon(QtWidgets.QStyle.SP_FileIcon)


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
