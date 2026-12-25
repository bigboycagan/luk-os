image := "localhost/luk-os-nvidia:dev"

default:
    @just --list

# Lint and unit tests; needs shellcheck and python3
check:
    shellcheck system/build.sh system/steps/*.sh tests/image/*.sh
    python3 -m unittest discover -s tests

build:
    podman build --tag {{ image }} .

# Checks that run inside the built image
smoke:
    podman run --rm --volume ./tests/image:/tests:ro,z {{ image }} /tests/smoke.sh
