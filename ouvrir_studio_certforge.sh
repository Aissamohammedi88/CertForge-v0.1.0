cat << 'EOF' > ~/ouvrir_studio_certforge.sh
#!/bin/bash
set -e

echo "=== 1. LIBÉRATION DU PORT 4040 ==="
fuser -k 4040/tcp 2>/dev/null || true

echo "=== 2. LOCALISATION DU BINAIRE RUST CERTFORGE ==="
BIN=""
for candidate in \
    "$HOME/cert_forge_v2_lab/cert_forge/target/release/cert_forge" \
    "$HOME/cert_forge_v2_lab/target/release/cert_forge" \
    "$(find "$HOME/cert_forge_v2_lab" -name "cert_forge" -type f -executable 2>/dev/null | grep release | head -n 1)"
do
    if [ -x "$candidate" ]; then
        BIN="$candidate"
        break
    fi
done

if [ -z "$BIN" ]; then
    echo "[-] Erreur : Binaire cert_forge introuvable dans ~/cert_forge_v2_lab."
    exit 1
fi

echo "[+] Binaire Rust validé : $BIN"
STORE="$HOME/cert_forge_v2_lab/forge_store"
mkdir -p "$STORE"

# Initialisation du trousseau si absent
"$BIN" new-forge --name "AK Forge" --store "$STORE" >/dev/null 2>&1 || true

echo "=== 3. GÉNÉRATION DU STUDIO EMBARQUÉ ==="
cat << PYEOF > ~/studio_certforge.py
import http.server
import socketserver
import json
import subprocess
import os
import sys

PORT = 4040
BIN = "$BIN"
STORE = "$STORE"

HTML = """<!DOCTYPE html>
<html lang="fr">
<head>
  <meta charset="UTF-8">
  <title>CertForge v0.2.0 — Studio d'Édition</title>
  <style>
    :root {
      --bg: #090d13;
      --card: #121822;
      --border: #232d3d;
      --red: #ff3366;
      --pink: #f43f5e;
      --blue: #38bdf8;
      --text: #f0f6fc;
      --muted: #8b949e;
      --code-bg: #05080c;
    }
    * { box-sizing: border-box; margin: 0; padding: 0; }
    body {
      background: radial-gradient(circle at 50% 0%, #200a18 0%, var(--bg) 75%);
      color: var(--text);
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
      padding: 24px;
      min-height: 100vh;
    }
    .container { max-width: 1120px; margin: 0 auto; }
    header {
      display: flex;
      justify-content: space-between;
      align-items: center;
      padding-bottom: 20px;
      border-bottom: 1px solid var(--border);
      margin-bottom: 24px;
    }
    h1 {
      font-size: 24px;
      background: linear-gradient(90deg, var(--red), var(--pink), var(--blue));
      -webkit-background-clip: text;
      -webkit-text-fill-color: transparent;
    }
    .status-badge {
      background: rgba(56, 189, 248, 0.1);
      border: 1px solid var(--blue);
      color: var(--blue);
      padding: 6px 14px;
      border-radius: 999px;
      font-size: 13px;
      font-family: monospace;
    }
    .grid { display: grid; grid-template-columns: 1fr 1fr; gap: 24px; }
    .card {
      background: var(--card);
      border: 1px solid var(--border);
      border-radius: 12px;
      padding: 22px;
      box-shadow: 0 10px 30px rgba(0,0,0,0.5);
    }
    h2 { font-size: 17px; margin-bottom: 14px; color: var(--blue); }
    label { display: block; font-size: 13px; color: var(--muted); margin-top: 12px; margin-bottom: 4px; }
    input, textarea {
      width: 100%;
      background: var(--code-bg);
      border: 1px solid var(--border);
      color: #fff;
      padding: 10px 12px;
      border-radius: 6px;
      font-size: 14px;
      font-family: inherit;
    }
    input:focus, textarea:focus { outline: none; border-color: var(--pink); }
    button {
      margin-top: 18px;
      width: 100%;
      background: linear-gradient(135deg, var(--red), var(--pink));
      color: #fff;
      border: none;
      padding: 12px;
      border-radius: 8px;
      font-weight: 600;
      font-size: 14px;
      cursor: pointer;
      transition: filter 0.2s;
    }
    button:hover { filter: brightness(1.15); }
    button.alt { background: linear-gradient(135deg, #0284c7, #2563eb); }
    pre {
      background: var(--code-bg);
      border: 1px solid var(--border);
      padding: 14px;
      border-radius: 8px;
      font-family: "JetBrains Mono", monospace;
      font-size: 13px;
      color: #7dd3fc;
      max-height: 380px;
      overflow: auto;
      white-space: pre-wrap;
    }
  </style>
</head>
<body>
  <div class="container">
    <header>
      <div>
        <h1>CertForge v0.2.0 · Studio d'Édition</h1>
        <p style="color: var(--muted); font-size: 13px; margin-top: 4px;">Ed25519 + SHA-256 Bare-Metal · Fondeur : AISSA MOHAMMEDI DGK</p>
      </div>
      <div class="status-badge">⚡ Moteur Rust Natif Connecté</div>
    </header>

    <div class="grid">
      <div class="card">
        <h2>1. Émettre un Certificat Numérique</h2>
        <label>Projet (OS, Hub, Binaire, Langage) :</label>
        <input id="p_project" value="iPhoxus Phone OS">

        <label>Titulaire (Fondateur) :</label>
        <input id="p_holder" value="Aissa Mohammedi DGK">

        <label>Capacité attestée :</label>
        <input id="p_ability" value="Construction bare-metal, hubs et langages">

        <label>Garantie cryptographique :</label>
        <input id="p_warranty" value="Intégrité Ed25519 + scellé SHA-256 canonique">

        <label>Règles contractuelles (séparées par une virgule) :</label>
        <input id="p_rules" value="Aucune modification après signature, Validation hors-ligne obligatoire">

        <label>Validité (jours) :</label>
        <input type="number" id="p_days" value="365">

        <button onclick="emettre()">⚡ Signer & Émettre</button>
      </div>

      <div class="card">
        <h2>2. Éditeur de Sceaux d'Artefact (ZIP)</h2>
        <p style="color: var(--muted); font-size: 13px;">
          Scellez bit-à-bit un ZIP d'OS ou d'application (ex. <code>iphoxus-phone.zip</code>).
        </p>
        <label>Chemin absolu du fichier ZIP :</label>
        <input id="z_path" placeholder="/home/nexus/Téléchargements/mon_projet.zip">

        <button class="alt" onclick="sceller()">🔒 Sceller l'Archive ZIP</button>
        <button class="alt" style="background: #1f2937; margin-top: 8px;" onclick="lister()">📋 Voir les Certificats Enregistrés</button>

        <h2 style="margin-top: 24px; font-size: 15px;">Sortie Cryptographique</h2>
        <pre id="out">Prêt. Cliquez sur une commande pour appeler le moteur Rust...</pre>
      </div>
    </div>
  </div>

  <script>
    async function emettre() {
      const out = document.getElementById('out');
      out.textContent = "Signature Ed25519 en cours...";
      const res = await fetch('/api/issue', {
        method: 'POST',
        headers: {'Content-Type': 'application/json'},
        body: JSON.stringify({
          project: document.getElementById('p_project').value,
          holder: document.getElementById('p_holder').value,
          ability: document.getElementById('p_ability').value,
          warranty: document.getElementById('p_warranty').value,
          rules: document.getElementById('p_rules').value,
          days: document.getElementById('p_days').value
        })
      });
      const data = await res.json();
      out.textContent = data.output;
    }

    async function sceller() {
      const out = document.getElementById('out');
      const zip = document.getElementById('z_path').value;
      if (!zip) { out.textContent = "[-] Indiquez le chemin du ZIP."; return; }
      out.textContent = "Calcul SHA-256 et scellage en cours...";
      const res = await fetch('/api/seal', {
        method: 'POST',
        headers: {'Content-Type': 'application/json'},
        body: JSON.stringify({
          zipPath: zip,
          project: document.getElementById('p_project').value,
          holder: document.getElementById('p_holder').value,
          days: document.getElementById('p_days').value
        })
      });
      const data = await res.json();
      out.textContent = data.output;
    }

    async function lister() {
      const out = document.getElementById('out');
      out.textContent = "Lecture du registre...";
      const res = await fetch('/api/list');
      const data = await res.json();
      out.textContent = data.output;
    }
  </script>
</body>
</html>
"""

class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path in ("/", "/index.html"):
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.end_headers()
            self.wfile.write(HTML.encode("utf-8"))
        elif self.path == "/api/list":
            p = subprocess.run([BIN, "list", "--store", STORE], capture_output=True, text=True)
            self.send_json({"output": p.stdout if p.stdout else p.stderr})
        else:
            self.send_error(404)

    def do_POST(self):
        length = int(self.headers.get('content-length', 0))
        body = json.loads(self.rfile.read(length).decode('utf-8'))

        if self.path == '/api/issue':
            rules = [r.strip() for r in body.get('rules', '').split(',') if r.strip()]
            cmd = [
                BIN, "issue",
                "--project", body.get('project', 'Projet'),
                "--holder", body.get('holder', 'Aissa Mohammedi DGK'),
                "--ability", body.get('ability', ''),
                "--warranty", body.get('warranty', ''),
                "--days", str(body.get('days', '365')),
                "--store", STORE
            ]
            for r in rules:
                cmd.extend(["--rule", r])
            p = subprocess.run(cmd, capture_output=True, text=True)
            self.send_json({"output": p.stdout if p.returncode == 0 else p.stderr})

        elif self.path == '/api/seal':
            zip_p = os.path.expanduser(body.get('zipPath', ''))
            cmd = [
                BIN, "seal", zip_p,
                "--project", body.get('project', 'Projet'),
                "--holder", body.get('holder', 'Aissa Mohammedi DGK'),
                "--days", str(body.get('days', '365')),
                "--store", STORE
            ]
            p = subprocess.run(cmd, capture_output=True, text=True)
            self.send_json({"output": p.stdout if p.returncode == 0 else p.stderr})

    def send_json(self, data):
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.end_headers()
        self.wfile.write(json.dumps(data).encode("utf-8"))

print(f"[+] Serveur CertForge écoute sur http://127.0.0.1:{PORT}")
socketserver.TCPServer.allow_reuse_address = True
with socketserver.TCPServer(("0.0.0.0", PORT), Handler) as httpd:
    httpd.serve_forever()
PYEOF

echo "=== 4. DÉMARRAGE DU STUDIO & OUVERTURE DE FIREFOX ==="
python3 "$HOME/studio_certforge.py" &
SERVER_PID=$!

sleep 1.5

# Test d'écoute du port avant ouverture
if curl -s -m 1 http://localhost:4040 >/dev/null; then
    echo "[+] Serveur actif et vérifié sur http://localhost:4040 !"
    xdg-open "http://localhost:4040" 2>/dev/null || sensible-browser "http://localhost:4040" || true
else
    echo "[-] Avertissement : Le serveur prend quelques secondes supplémentaires."
fi

wait $SERVER_PID
EOF

chmod +x ~/ouvrir_studio_certforge.sh
bash ~/ouvrir_studio_certforge.sh
