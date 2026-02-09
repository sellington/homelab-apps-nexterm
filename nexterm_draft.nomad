job "nexterm" {
  datacenters = ["homelab"]
  type        = "service"

  group "app" {
    count = 1

    network {
      port "http" {
        to = 6989
      }
    }

    task "nexterm" {
      driver = "docker"

      config {
        image = "germannewsmaker/nexterm:latest"
        ports = ["http"]
        volumes = [
          "/mnt/storage/nexterm/data:/app/data"
        ]
        shm_size = 2147483648 # 2GB bytes
      }

      env {
        SERVER_PORT = "6989"
        NODE_ENV = "production"
        ENCRYPTION_KEY = "${ENCRYPTION_KEY}" # Needs interpolation from user env or hardcoded/template? 
        # CAUTION: The compose file uses ${ENCRYPTION_KEY}. If this is a secret, we need it.

      }
      
      # Since we don't have the key here, I will use a placeholder or check env.
      # User instruction: "Make sure you define adequate resources".
      # I'll check for .env first.

      service {
        name = "nexterm"
        port = "http"
        tags = [
          "traefik.enable=true",
          
          # Middleware 1: Sockets
          "traefik.http.middlewares.nexterm-sockets.buffering.maxRequestBodyBytes=0",
          "traefik.http.middlewares.nexterm-sockets.buffering.maxResponseBodyBytes=0",
          "traefik.http.middlewares.nexterm-sockets.buffering.memRequestBodyBytes=0",
          "traefik.http.middlewares.nexterm-sockets.buffering.memResponseBodyBytes=0",
          "traefik.http.middlewares.nexterm-sockets.buffering.retryExpression=IsNetworkError() && Attempts() <= 2",
          
          # Middleware 2: Headers
          "traefik.http.middlewares.nexterm-headers.headers.customrequestheaders.X-Forwarded-Proto=https",
          
          # Router: Internal
          "traefik.http.routers.nexterm.rule=Host(`nexterm.lab.sellingtron.com`)",
          "traefik.http.routers.nexterm.entrypoints=websecure",
          "traefik.http.routers.nexterm.tls.certresolver=letsencrypt",
          "traefik.http.routers.nexterm.middlewares=nexterm-sockets,nexterm-headers",
          
          # Router: External
          "traefik.http.routers.nexterm-external.rule=Host(`nexterm.sellingtron.com`)",
          "traefik.http.routers.nexterm-external.entrypoints=websecure",
          "traefik.http.routers.nexterm-external.tls.certresolver=letsencrypt",
          "traefik.http.routers.nexterm-external.middlewares=nexterm-sockets,nexterm-headers"
        ]
        check {
          type     = "http"
          path     = "/"
          interval = "60s"
          timeout  = "15s"
        }
      }

      resources {
        cpu    = 1000
        memory = 2048
      }
    }
  }
}
