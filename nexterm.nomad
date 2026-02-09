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
        image = "germannewsmaker/nexterm@sha256:964ee298f99d5c50b5abd4ee8e7b2ccc986db11db131f5be533828e75e2aff80"
        ports = ["http"]
        volumes = [
          "/mnt/storage/nexterm/data:/app/data"
        ]
        shm_size = 2147483648
      }

      env {
        SERVER_PORT = "6989"
        NODE_ENV = "production"
        ENCRYPTION_KEY = "0d32754730d075f80abe8e1d25d5929312f2b269a854609e7d0f60712a521306"
      }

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
