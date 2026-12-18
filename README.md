# CertForge-v0.1.0
    un projet (OS, hub, langage, API) appartient a un titulaire ;     le titulaire possede une capacite precise ;     une garantie est portee sur le contenu emis ;     des regles liees (immutabilite, validation crypto...) sont contractuelles.  La preuve est mathematique : celui qui altere un seul caractere est attrape.
══════════════════════════════════════════════════════════════
  CertForge v0.1.0 — Forge de certificats numeriques inviolables
  Ed25519 + SHA-256 — ecrit en Rust pour etre juste, exact, inviolable
  Fonde, code et signe par : AISSA MOHAMMEDI DGK
  Batisseur bare-metal — 2-3 OS et 4 hubs par semaine.
══════════════════════════════════════════════════════════════
CertForge

Un generateur de certificats numeriques de capacite + garantie (ability/warranty),
meilleur que la verification GitHub : un fichier JSON portable, signe Ed25519,
scelle SHA-256, verifiable hors-ligne en une commande — sans serveur, sans compte,
sans badge retirable a distance.
Le concept

Un certificat CertForge atteste que :

    un projet (OS, hub, langage, API) appartient a un titulaire ;
    le titulaire possede une capacite precise ;
    une garantie est portee sur le contenu emis ;
    des regles liees (immutabilite, validation crypto...) sont contractuelles.

La preuve est mathematique : celui qui altere un seul caractere est attrape.
Pourquoi mieux que GitHub
Besoin	GitHub (badges GPG/SSH)	CertForge
Objet certifie	commits / tags	capacites + garanties + regles d'un batisseur
Verification	web de confiance + compte GitHub	1 commande, hors-ligne, 64 hex de cle publique
Altération detectee	badge retire cote serveur	preuve mathematique locale immediate (SHA-256)
Revocation	pas granulaire par artefact	liste de revocation SIGNEE Ed25519
Expiration	non	native (--days / certificat perpetuel)
Infrastructure	proprietaire, centralisee	zero serveur, code Rust auditable (~700 lignes)
Securite du langage	n/a (infra web)	Rust : memoire sure, pas de UB, pas de buffer overflow
Les 5 boucliers

    Integrite — le payload est serialise canoniquement puis hache en SHA-256 ;
    toute retouche du titulaire, d'une regle ou d'une clause -> FALSIFIE.
    Authenticite — signature Ed25519 (ed25519-dalek, temps constant) ;
    fausse signature -> SIGNATURE INVALIDE.
    Expiration — expires_at RFC3339 natif ; perime -> EXPIRE.
    Revocation — entrees de revocation elles-memes signees par la forge ;
    une revocation forgée est rejetée, un certificat revoque -> REVOQUE.
    Identite persistante — la cle de forge n'est plus epheme : creee une fois,
    stockee keys/forge_key.json en chmod 0600, rechargee ensuite (meme cle a vie).

Corrections chirurgicales (socle du batisseur conserve)

Le code original (structs CertificatePayload/SignedCertificate,
canonical_bytes/digest_hex, issue_certificate, verify_certificate,
la demo d'alteration) a ete conserve integralement et renforce :

    Cle epheme a chaque run -> identite de forge persistante (0600).
    Pas de revocation -> revocations signees Ed25519.
    Pas d'expiration -> expires_at + --days / --no-expiry.
    Pas de CLI -> 9 commandes + codes de sortie CI (0/1/2).
    Ajout de cert_id derive du SHA-256 (identifiant unique inalterable).
    Registre des certificats (registry.json) + magasin portable.
    Champ schema: certforge/v1 pour evoluer sans casser la verification.
    Verifieur a 4 niveaux avec motif precis (VALIDE/FALSIFIE/SIGNATURE INVALIDE/EXPIRE/REVOQUE).

Compilation
bash

cargo build --release
# binaire : target/release/cert_forge (ou bin/cert_forge dans l'archive)

Utilisation
bash

# 1) Creer l'identite de la forge (une fois)
./cert_forge new-forge --name "AK Forge" --store forge_store

# 2) Emettre un certificat
./cert_forge issue \
  --project "iPhoxus" \
  --holder "Aissa Mohammedi DGK" \
  --ability "Construction d'OS bare-metal, hubs et langages" \
  --warranty "Integrite cryptographique Ed25519 + SHA-256" \
  --rule "Aucune modification apres signature" \
  --rule "Validation hors-ligne obligatoire" \
  --days 365 --store forge_store

# 3) Verifier (exit 0 = VALIDE)
./cert_forge verify forge_store/certs/iphoxus-*.json --store forge_store

# 4) Revoquer (entree signee)
./cert_forge revoke --cert-id <ID> --reason "Rotation de cle" --store forge_store

# 5) Lister / afficher / demo
./cert_forge list --store forge_store
./cert_forge show forge_store/certs/iphoxus-*.json
./cert_forge demo
./cert_forge about

Format du certificat
json

{
  "payload": {
    "schema": "certforge/v1",
    "project": "iPhoxus",
    "holder": "Aissa Mohammedi DGK",
    "ability": "Construction d'OS bare-metal, hubs et langages",
    "warranty": "Integrite cryptographique Ed25519 + SHA-256",
    "rules": ["Aucune modification apres signature", "..."],
    "issuer": "AK Forge — fonde par Aissa Mohammedi DGK",
    "issued_at": "2026-12-18T03:47:38Z",
    "expires_at": "2027-12-18T03:47:38Z"
  },
  "payload_sha256": "<scelle d'integrite>",
  "cert_id": "<= payload_sha256",
  "signature_hex": "<Ed25519, 64 octets>",
  "public_key_hex": "<Ed25519, 32 octets>"
}

Auto-tests
bash

cargo test                 # 5 tests unitaires : canonique, cycle, alteration,
                           # mauvaise cle, expiration
bash scripts/selftest.sh   # 12 verifications bout-en-bout

Resultat de reference : SELFTEST CERTFORGE : TOUT PASSE.
Modele de menace (honnete)

    Alteration du JSON -> attrapee par le SHA-256 canonique.
    Faux certificat (autre cle) -> attrapee par Ed25519.
    Rejeu d'un vieux certificat -> attrape par expires_at.
    Revocation fabriquee -> chaque entree est signee ; sans la cle de forge, rien.
    Limite : celui qui vole keys/forge_key.json tient la forge.
    Fichier en 0600, jamais partage ; rotation = rm puis new-forge.

Signature du fondateur

Ce projet, son code, sa banniere et chaque certificat emis portent la signature :
AISSA MOHAMMEDI DGK
Fondeur — Batisseur bare-metal
