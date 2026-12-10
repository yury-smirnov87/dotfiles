#!/usr/bin/env bash
set -e
export DEBIAN_FRONTEND=noninteractive

echo "Configuring additional repositories"

sudo apt-get update
sudo apt-get install -y wget gpg lsb-release sed

# 1. Update main sources to include contrib/non-free
if ! grep -qE "\bnon-free($|[[:space:]])\b" /etc/apt/sources.list; then
    echo "Updating sources.list to include contrib and non-free..."
    sudo sed -i -E "s/^(deb(-src)? +[^ ]+ +[^ ]+ +)main.*/\1 main contrib non-free non-free-firmware/" /etc/apt/sources.list
fi


# Function to safely add a repo only if the list doesn't exist
add_repo() {
    local name=$1
    local key_url=$2
    local repo_line=$3
    local keyring="/etc/apt/keyrings/${name}.gpg"
    local listfile="/etc/apt/sources.list.d/${name}.list"

    if [[ ! -f "$keyring" ]]; then
        echo "Adding $name GPG key..."
        wget -qO - "$key_url" | sudo gpg --dearmor -o "$keyring"
        sudo chmod 644 "$keyring"
    fi

    if [[ ! -f "$listfile" ]]; then
        echo "Adding $name repository list..."
        echo "$repo_line" | sudo tee "$listfile" > /dev/null
    fi
}

sudo mkdir -p /etc/apt/keyrings

# 2. XanMod
add_repo "xanmod" \
    "https://dl.xanmod.org/archive.key" \
    "deb [signed-by=/etc/apt/keyrings/xanmod.gpg] http://deb.xanmod.org $(lsb_release -sc) main non-free"


# 4. WezTerm
add_repo "wezterm" \
    "https://apt.fury.io/wez/gpg.key" \
    "deb [signed-by=/etc/apt/keyrings/wezterm.gpg] https://apt.fury.io/wez/ * *"

# 5. Docker (Official Upstream)
add_repo "docker" \
    "https://download.docker.com/linux/debian/gpg" \
    "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/debian $(lsb_release -sc) stable"

# 6. Teams for Linux
add_repo "teams-for-linux" \
    "https://repo.teamsforlinux.de/teams-for-linux.asc" \
    "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/teams-for-linux.gpg] https://repo.teamsforlinux.de/debian/ stable main"

# 6. Remove legacy/distro-provided docker packages
LEGACY_PACKAGES=(
    docker.io
    docker-doc
    docker-compose
    docker-compose-v2
    podman-docker
    containerd
    runc
)

for pkg in "${LEGACY_PACKAGES[@]}"; do
    if dpkg -l | grep -q "^ii  $pkg"; then
        echo "Removing legacy package: $pkg"
        sudo apt-get purge -y "$pkg"
    fi
done
sudo apt-get autoremove -y

sudo apt-get update

echo "Finished configuring additional repositories"
