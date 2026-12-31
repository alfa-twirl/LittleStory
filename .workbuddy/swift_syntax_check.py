import os, sys
import tree_sitter, tree_sitter_swift

lang = tree_sitter.Language(tree_sitter_swift.language())
parser = tree_sitter.Parser(lang)

root = r"E:/project/LittleStory/ios/TwirlStory"
files = []
for d, _, fs in os.walk(root):
    for f in fs:
        if f.endswith(".swift"):
            files.append(os.path.join(d, f))

total_errors = 0
for path in sorted(files):
    src = open(path, "rb").read()
    tree = parser.parse(src)
    errors = []
    def walk(node):
        if node.type == "ERROR" or node.is_missing:
            errors.append(node)
        for c in node.children:
            walk(c)
    walk(tree.root_node)
    rel = os.path.relpath(path, root)
    if errors:
        total_errors += len(errors)
        print(f"FAIL {rel}: {len(errors)} problem(s)")
        for e in errors[:10]:
            line = e.start_point[0] + 1
            text = src.splitlines()[line - 1].decode("utf-8", "replace").strip() if line - 1 < len(src.splitlines()) else ""
            print(f"   line {line}: {e.type}{' missing' if e.is_missing else ''} -> {text[:120]}")
    else:
        print(f"OK   {rel}")
print("TOTAL PROBLEMS:", total_errors)
