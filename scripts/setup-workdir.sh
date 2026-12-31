# Source once per setup script. Only remove the directory created by this run.
setup_workdir() {
    local parent=${1:-${TMPDIR:-/tmp}}
    parent=$(cd -- "$parent" && pwd -P) || return 1
    workdir=$(mktemp -d -- "${parent%/}/fedora-setup.XXXXXXXX") || return 1
    trap cleanup_setup EXIT
    trap 'exit 129' HUP
    trap 'exit 130' INT
    trap 'exit 143' TERM
}

cleanup_setup() {
    trap '' HUP INT TERM
    rm -rf -- "$workdir"
}
