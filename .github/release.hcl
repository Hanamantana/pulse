variable "PULSE_IMAGE" {}
variable "GITHUB_REPOSITORY" {}

variable "PULSE_VERSION" {
  validation {
    condition     = PULSE_VERSION != "slim"
    error_message = "The slim tag is reserved for the rolling slim image."
  }
}

# BuildKit shares the Dockerfile's builder stage across all three exports.
group "release" {
  targets = ["full", "slim", "binary"]
}

target "_image" {
  platforms = ["linux/amd64"]
  output    = ["type=registry"]
  labels = {
    "org.opencontainers.image.source"   = "https://github.com/${GITHUB_REPOSITORY}"
    "org.opencontainers.image.licenses" = "AGPL-3.0"
  }
}

target "full" {
  inherits = ["_image"]
  target   = "full"
  tags     = ["${PULSE_IMAGE}:${PULSE_VERSION}", "${PULSE_IMAGE}:latest"]
  labels = {
    "org.opencontainers.image.description" = "High-speed subscription gateway for Remnawave, written in Blood"
  }
}

target "slim" {
  inherits = ["_image"]
  target   = "slim"
  tags     = ["${PULSE_IMAGE}:${PULSE_VERSION}-slim", "${PULSE_IMAGE}:slim"]
  labels = {
    "org.opencontainers.image.description" = "High-speed subscription gateway for Remnawave, written in Blood (slim)"
  }
}

target "binary" {
  target    = "binary"
  platforms = ["linux/amd64"]
  output    = ["type=local,dest=dist"]
}
