"""A small s-expression reader for SuperTux's level (.stl) and tileset (.strf) files. Part of
tools/supertux_import.py (a tool we run by hand, not used by the game).

Lists become Python lists; a symbol becomes a str; a quoted string becomes a Str (a str subclass, so
`isinstance(x, Str)` tells it from a symbol); numbers become int or float; #t and #f become True and False.
`;` starts a comment to the end of the line."""
import re

_TOKEN = re.compile(r'''\s+|;[^\n]*|(?P<open>\()|(?P<close>\))|"(?P<str>(?:[^"\\]|\\.)*)"|(?P<atom>[^\s()";]+)''')


class Str(str):
    """A quoted string, as opposed to a bare symbol."""


def parse(text: str):
    """Reads the first top-level form of `text`."""
    stack: list[list] = [[]]
    for m in _TOKEN.finditer(text):
        if m.group("open"):
            stack.append([])
        elif m.group("close"):
            if len(stack) < 2:
                raise ValueError("unbalanced )")
            done = stack.pop()
            stack[-1].append(done)
        elif m.group("str") is not None:
            raw = m.group("str")
            stack[-1].append(Str(raw.replace('\\"', '"').replace("\\n", "\n").replace("\\\\", "\\")))
        elif m.group("atom") is not None:
            stack[-1].append(_atom(m.group("atom")))
    if len(stack) != 1:
        raise ValueError("unbalanced (")
    return stack[0][0] if stack[0] else None


def _atom(token: str):
    if token == "#t":
        return True
    if token == "#f":
        return False
    try:
        return int(token)
    except ValueError:
        pass
    try:
        return float(token)
    except ValueError:
        return token


def head(form) -> str | None:
    """The first symbol of a list form, e.g. 'tilemap'."""
    if isinstance(form, list) and form and isinstance(form[0], str) and not isinstance(form[0], Str):
        return form[0]
    return None


def children(form, name: str) -> list[list]:
    """Every direct child list whose head is `name`."""
    return [c for c in form[1:] if head(c) == name]


def child(form, name: str):
    found = children(form, name)
    return found[0] if found else None


def value(form, name: str, default=None):
    """The single value of a direct child like (width 225), or `default`."""
    c = child(form, name)
    if c is None or len(c) < 2:
        return default
    v = c[1]
    # (name (_ "Title")) is a translatable string
    if isinstance(v, list) and head(v) == "_" and len(v) > 1:
        return v[1]
    return v
