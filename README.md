[Audiobookshelf](https://github.com/advplyr/audiobookshelf) is an open-source, self-hosted server for audiobooks and podcasts. It streams to a web UI and mobile apps, syncs listening progress across devices, supports multiple users, fetches book metadata and covers, and can download new podcast episodes automatically.

I'd love to see a LinuxServer image for it. It sits naturally next to the *arr apps and Jellyfin, and the upstream image doesn't follow the PUID/PGID/UMASK conventions that the rest of my media stack relies on.

**How I use it today**

I run `advplyr/audiobookshelf` on Kubernetes, sharing a library with my LinuxServer *arr containers. To make the permissions line up, I have to:

- set the user and group directly, because PUID and PGID are ignored
- override the startup command to set `umask 002`, because UMASK is ignored and new files need to be group-writable
- move the listener off port 80, because a non-root user can't bind it

I also keep `/metadata/tmp` and `/metadata/cache` on local disk, since both are scratch data and the rest of my app storage is on the network.

Here is the Docker Compose equivalent of my setup:

```yaml
services:
  audiobookshelf:
    image: ghcr.io/advplyr/audiobookshelf:2.36.0
    container_name: audiobookshelf
    user: "1000:954"
    entrypoint: ["tini", "--", "sh", "-c", "umask 002 && exec node index.js"]
    environment:
      - TZ=Etc/UTC
      - PORT=13378
    ports:
      - 13378:13378
    volumes:
      - ./config:/config
      - ./metadata:/metadata
      - /path/to/audiobooks:/audiobooks
      - /path/to/audiobooks/_podcasts:/podcasts
    restart: unless-stopped
```

With a LinuxServer image, the workarounds would become the usual `PUID`, `PGID` and `UMASK` variables, and Docker Mods would be available too.
