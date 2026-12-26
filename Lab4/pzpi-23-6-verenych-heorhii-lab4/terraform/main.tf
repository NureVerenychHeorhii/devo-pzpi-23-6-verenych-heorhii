terraform {
  required_version = ">= 1.5"
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

# Адресу Docker провайдер бере зі змінної середовища DOCKER_HOST
provider "docker" {}

resource "docker_network" "lab" {
  name = "terraform-lab"
}

resource "docker_image" "nginx" {
  name         = "nginx:alpine"
  keep_locally = false
}

resource "docker_container" "nginx" {
  image = docker_image.nginx.image_id
  name  = "terraform-managed-nginx"

  networks_advanced {
    name = docker_network.lab.name
  }

  ports {
    internal = 80
    external = 8082
  }
}

output "url" {
  value = "http://localhost:${docker_container.nginx.ports[0].external}"
}
