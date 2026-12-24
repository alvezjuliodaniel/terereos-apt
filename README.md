# yvyrust-apt

Repositorio apt de YvyRust OS (escritorio, apps y YvyRust Office): Debian 13
(trixie), amd64, firmado con la clave propia de YvyRust. Se sirve con GitHub Pages desde la raíz de este
repositorio: `https://alvezjuliodaniel.github.io/yvyrust-apt`.

Esta carpeta es la plantilla: cuando exista el repositorio `yvyrust-apt` en
GitHub, se copia su contenido a la raíz y se activa Pages (lo hace Julio).

## Instalar en un equipo con Debian 13

```sh
wget https://alvezjuliodaniel.github.io/yvyrust-apt/yvyrust-archive-keyring.deb
sudo apt install ./yvyrust-archive-keyring.deb
sudo apt update && sudo apt install yvyrust-full
```

El paquete `yvyrust-archive-keyring` deja la clave en
`/usr/share/keyrings/yvyrust-archive-keyring.gpg` y el origen en
`/etc/apt/sources.list.d/yvyrust.sources` (`Signed-By:` a esa clave). No
usa ni necesita ningún otro repositorio que no sea de Debian.

## Publicar (Julio, en su máquina)

1. En el escritorio (y lo mismo en oficina): `scripts/build-deb.sh`, `scripts/build-meta.sh` y
   `scripts/subir-entrante.sh ../yvyrust-apt` (copia los .deb a
   `entrante/` y hace commit).
2. Acá: `export GNUPGHOME=~/.yvyrust-gnupg` y `scripts/publicar-entrante.sh`
   (mueve a `pool/`, arma y firma `dists/trixie` y `dists/stable`, deja
   `yvyrust-archive-keyring.asc` y `.deb` en la raíz y pregunta antes del
   push).

La clave privada vive solo en `~/.yvyrust-gnupg` de Julio, separada de
cualquier otra clave. Ver `docs/yvyrust/apt.md` del escritorio.
