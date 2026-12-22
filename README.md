[Audiobookshelf](https://github.com/advplyr/audiobookshelf) is an open-source, self-hosted server for audiobooks and podcasts. It streams to a web UI and mobile apps, syncs listening progress across devices, supports multiple users, fetches book metadata and covers, and can download new podcast episodes automatically.

This is a linuxserver.io-compatible Docker image build.

## Deploying with Docker Compose

```yaml
services:
  audiobookshelf:
    image: docker.io/faangbait/audiobookshelf:latest
    container_name: audiobookshelf
    environment: # Supports all the standard linuxserver.io variables in their standard format. Look at any of their README files to understand what is available.
      - PUID=1000
      - PGID=954
      - UMASK=002
      - TZ=Etc/UTC
    ports:
      - 13378:13378
    volumes:
      - ./config:/config
      - ./metadata:/metadata
      - /path/to/audiobooks:/audiobooks
      - /path/to/audiobooks/_podcasts:/podcasts
    restart: unless-stopped
```

## Deploying with K8s

```yaml
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: audiobookshelf
  namespace: news
  labels:
    app.kubernetes.io/name: audiobookshelf
    app.kubernetes.io/part-of: audiobookshelf
    app.kubernetes.io/release: stable
  annotations:
    a8r.io/description: "Self-hosted media server for audiobooks and podcasts"
    a8r.io/owner: "@advplyr"
    a8r.io/repository: "https://github.com/faangbait/docker-audiobookshelf"
spec:
  serviceName: audiobookshelf
  replicas: 1
  selector:
    matchLabels:
      app.kubernetes.io/name: audiobookshelf-web
  template:
    metadata:
      labels:
        app.kubernetes.io/name: audiobookshelf-web
        app.kubernetes.io/part-of: audiobookshelf
    spec:
      imagePullSecrets:
        - name: regcred
      containers:
      - name: audiobookshelf-web
        image: docker.io/faangbait/audiobookshelf:latest
        envFrom:
        - configMapRef:
            name: lsio-conf
        volumeMounts:
        - mountPath: /config
          name: cfg
          subPath: config
        - mountPath: /metadata
          name: cfg
          subPath: metadata
        # Keep ABS scratch off durable storage: /metadata/tmp is upload staging
        # and /metadata/cache is regenerable resized-image cache. Both overlay
        # node-local disk; the durable dirs (items/, authors/, backups/,
        # logs/) stay on the glass-cfg PVC above.
        - mountPath: /metadata/tmp
          name: scratch-tmp
        - mountPath: /metadata/cache
          name: scratch-cache
        - mountPath: /audiobooks
          name: audiobooks
        - mountPath: /podcasts
          name: audiobooks
          subPath: _podcasts
        resources:
          requests:
            memory: 512Mi
            cpu: ".25"
          limits:
            memory: 2Gi
            cpu: "2"
      volumes:
        - name: cfg
          persistentVolumeClaim:
            claimName: audiobookshelf-cfg
        - name: scratch-tmp
          emptyDir:
            sizeLimit: 10Gi
        - name: scratch-cache
          emptyDir:
            sizeLimit: 5Gi
        - name: audiobooks
          persistentVolumeClaim:
            claimName: bulk-audiobooks
```
