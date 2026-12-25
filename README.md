# terereos-apt

Repositorio apt de Tereré OS (escritorio, apps y Tereré Office): Debian 13
(trixie), amd64, firmado con la clave propia de Tereré OS. Se sirve con GitHub Pages desde la raíz de este
repositorio: `https://alvezjuliodaniel.github.io/terereos-apt`.

## Instalar en un equipo con Debian 13

```sh
wget https://alvezjuliodaniel.github.io/terereos-apt/terereos-archive-keyring.deb
sudo apt install ./terereos-archive-keyring.deb
sudo apt update && sudo apt install terereos-full
```

El paquete `terereos-archive-keyring` deja la clave en
`/usr/share/keyrings/terereos-archive-keyring.gpg` y el origen en
`/etc/apt/sources.list.d/terereos.sources` (`Signed-By:` a esa clave). No
usa ni necesita ningún otro repositorio que no sea de Debian.

## Publicar (Julio, en su máquina)

1. En el escritorio (y lo mismo en oficina): `scripts/build-deb.sh`, `scripts/build-meta.sh` y
   `scripts/subir-entrante.sh ../terereos-apt` (copia los .deb a
   `entrante/` y hace commit).
2. Acá: `export GNUPGHOME=~/.terereos-gnupg` y `scripts/publicar-entrante.sh`
   (mueve a `pool/`, arma y firma `dists/trixie` y `dists/stable`, deja
   `terereos-archive-keyring.asc` y `.deb` en la raíz y pregunta antes del
   push).

La clave privada vive solo en `~/.terereos-gnupg` de Julio, separada de
cualquier otra clave. Ver `docs/terereos/apt.md` del escritorio.
