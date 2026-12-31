"""Find Synapse-only code in notebooks.   Usage: python3 scan_notebooks.py <folder with .ipynb files>"""
import json, pathlib, re, sys

PATTERNS = {
    r"mssparkutils\.credentials\.getSecretWithLS": "Use notebookutils.credentials.getSecret(vault_url, secret_name)",
    r"TokenLibrary": "Remove. Use notebookutils.credentials or a service principal",
    r"linkedService": "Remove. Linked services do not exist in Fabric Spark",
    r"mssparkutils\.(?!credentials\.getSecretWithLS)": "Rename to notebookutils",
    r"com\.microsoft\.spark\.sqlanalytics": "Use com.microsoft.spark.fabric",
    r"\.synapsesql\(": "Change to <warehouse>.<schema>.<table>",
    r"abfss://[^\"']*\.dfs\.core\.windows\.net": "Use a OneLake shortcut (Files/...) or a OneLake path",
    r"spark\.catalog\.(listDatabases|currentDatabase|getDatabase|registerFunction|listFunctions|functionExists)": "Use spark.sql(...) or spark.udf.register",
}
total = 0
for file in sorted(pathlib.Path(sys.argv[1]).rglob("*.ipynb")):
    for n, cell in enumerate(json.loads(file.read_text(encoding="utf-8"))["cells"], 1):
        if cell["cell_type"] != "code": continue
        for line in "".join(cell["source"]).splitlines():
            for pattern, advice in PATTERNS.items():
                if re.search(pattern, line):
                    total += 1
                    print(f"{file.name} | cell {n} | {line.strip()[:70]}\n    -> {advice}")
print("Lines to change:", total)
