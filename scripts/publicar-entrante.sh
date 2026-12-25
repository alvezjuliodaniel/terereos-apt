#!/bin/sh
# Publica en el repositorio apt de Tereré OS los .deb que esperan en entrante/
# y firma los índices con la clave de Tereré OS (la privada no sale de la
# máquina de Julio).
#
# Uso, desde la raíz de terereos-apt:
#   export GNUPGHOME=~/.terereos-gnupg
#   scripts/publicar-entrante.sh            (pregunta antes del push)
#   SIN_PUSH=1 scripts/publicar-entrante.sh (solo arma y firma)
#   SIN_FIRMA=1 SIN_PUSH=1 ...              (solo índices, para probar)
#
# Una sola suite: trixie (alias stable), amd64. Cada paquete nuevo
# reemplaza a sus versiones anteriores en pool/.
#
# Necesita: git, gpg, dpkg-scanpackages (dpkg-dev), gzip y python3.
set -eu
cd "$(dirname "$0")/.."

SUITE=trixie
ARQS=${ARQS:-"amd64"}
DESC="Tereré OS: paquetes propios para Debian 13 (trixie)"

[ "${SIN_PUSH:-0}" = 1 ] || git pull --ff-only
if [ "${SIN_FIRMA:-0}" != 1 ]; then
    FIRMA=${FIRMA:-$(gpg --with-colons --list-secret-keys | awk -F: '/^fpr:/ {print $10; exit}')}
    [ -n "$FIRMA" ] || { echo "No hay clave privada en GNUPGHOME=${GNUPGHOME:-~/.gnupg}" >&2; exit 1; }
fi

# 1) Paquetes nuevos a pool/.
set -- entrante/*.deb
if [ -f "$1" ]; then
    for deb in "$@"; do
        pkg=$(dpkg-deb -f "$deb" Package)
        arq=$(dpkg-deb -f "$deb" Architecture)
        ver=$(dpkg-deb -f "$deb" Version)
        case "$pkg" in terereos*) ;; *) echo "No es un paquete de Tereré OS: $deb" >&2; exit 1 ;; esac
        l=$(printf %s "$pkg" | cut -c1)
        dir="pool/main/$l/$pkg"
        mkdir -p "$dir"
        for viejo in "$dir"/*_"$arq".deb; do
            [ -f "$viejo" ] || continue
            git rm -q --ignore-unmatch "$viejo" 2>/dev/null || true; rm -f "$viejo"
        done
        # git rm borra también la carpeta si queda vacía.
        mkdir -p "$dir"
        git mv -f "$deb" "$dir/" 2>/dev/null || mv "$deb" "$dir/"
        echo "  $pkg $ver $arq"
    done
elif [ "${SOLO_INDICES:-0}" != 1 ]; then
    echo "entrante/ está vacía (SOLO_INDICES=1 rearma los índices igual)" >&2
    exit 1
fi

# 2) Índices.
rm -rf "dists/$SUITE"
for a in $ARQS; do
    D="dists/$SUITE/main/binary-$a"
    mkdir -p "$D"
    printf 'Archive: stable\nComponent: main\nOrigin: TerereOS\nLabel: TerereOS\nArchitecture: %s\nDescription: %s\n' \
        "$a" "$DESC" > "$D/Release"
    dpkg-scanpackages -m -a "$a" pool /dev/null 2>/dev/null > "$D/Packages"
    gzip -9nc "$D/Packages" > "$D/Packages.gz"
done
python3 -I - "$SUITE" "$DESC" $ARQS <<'PY'
import email.utils, hashlib, os, sys
s, desc, arqs = sys.argv[1], sys.argv[2], sys.argv[3:]
base = 'dists/' + s
files = []
for a in arqs:
    files += ['main/binary-%s/%s' % (a, f) for f in ('Packages', 'Packages.gz', 'Release')]
fecha = email.utils.formatdate(usegmt=True).replace('GMT', 'UTC')
out = ('Origin: TerereOS\nLabel: TerereOS\nSuite: stable\nCodename: %s\nDate: %s\n'
       'Architectures: %s\nComponents: main\nDescription: %s\n') % (s, fecha, ' '.join(arqs), desc)
for nombre, alg in (('MD5Sum', 'md5'), ('SHA1', 'sha1'), ('SHA256', 'sha256')):
    out += nombre + ':\n'
    for f in files:
        b = open(os.path.join(base, f), 'rb').read()
        out += ' %s %d %s\n' % (hashlib.new(alg, b).hexdigest(), len(b), f)
open(os.path.join(base, 'Release'), 'w').write(out)
PY
# 3) Firma (pide la frase de paso si la clave tiene).
if [ "${SIN_FIRMA:-0}" != 1 ]; then
    gpg --default-key "$FIRMA" --clearsign -o "dists/$SUITE/InRelease" "dists/$SUITE/Release"
    gpg --default-key "$FIRMA" -abs -o "dists/$SUITE/Release.gpg" "dists/$SUITE/Release"
    gpg --verify "dists/$SUITE/InRelease"
fi
# Alias stable = trixie (GitHub Pages no sigue enlaces).
rm -rf dists/stable && cp -r "dists/$SUITE" dists/stable

# 4) Clave pública y paquete del keyring en la raíz (para instalar a mano).
if [ "${SIN_FIRMA:-0}" != 1 ]; then
    gpg --armor --export "$FIRMA" > terereos-archive-keyring.asc
    kr=$(find pool -name 'terereos-archive-keyring_*_all.deb' | sort -V | tail -1)
    [ -z "$kr" ] || cp "$kr" terereos-archive-keyring.deb
fi

resumen=$(for a in $ARQS; do
    printf '%s/%s %s, ' "$SUITE" "$a" "$(grep -c '^Package:' "dists/$SUITE/main/binary-$a/Packages" || true)"
done)
echo "Índices: ${resumen%, }"
[ "${SIN_FIRMA:-0}" = 1 ] && exit 0
[ "${SIN_COMMIT:-0}" = 1 ] && exit 0
git add -A
git commit -qm "Publicar: ${resumen%, }; firmado con ${FIRMA#"${FIRMA%????????}"}"
git --no-pager log --oneline -1
if [ "${SIN_PUSH:-0}" != 1 ]; then
    printf '¿Subir a GitHub? [s/N] '
    read -r r
    case "$r" in
        [sS]*) git push ;;
        *) echo "No se subió. Para subirlo: git push" ;;
    esac
fi
