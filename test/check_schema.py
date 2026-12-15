"""Check JSON on stdin against the small subset of JSON Schema headroom uses.
Usage: check_schema.py SCHEMA.json < output"""
import json
import sys

schema = json.load(open(sys.argv[1]))
doc = json.load(sys.stdin)
types = {"object": dict, "array": list, "string": str, "boolean": bool, "integer": int, "number": (int, float)}


def check(node, value, path):
    t = node.get("type")
    if t:
        ok = isinstance(value, types[t]) and not (t in ("integer", "number") and isinstance(value, bool))
        assert ok, f"{path}: expected {t}, got {value!r}"
    if "const" in node:
        assert value == node["const"], f"{path}: expected {node['const']!r}"
    if "enum" in node:
        assert value in node["enum"], f"{path}: {value!r} not in {node['enum']}"
    if t == "object":
        for k in node.get("required", []):
            assert k in value, f"{path}: missing {k}"
        if node.get("additionalProperties") is False:
            extra = set(value) - set(node.get("properties", {}))
            assert not extra, f"{path}: unexpected {sorted(extra)}"
        for k, sub in node.get("properties", {}).items():
            if k in value:
                check(sub, value[k], f"{path}.{k}")
    if t == "array":
        for i, v in enumerate(value):
            check(node.get("items", {}), v, f"{path}[{i}]")


check(schema, doc, "$")
