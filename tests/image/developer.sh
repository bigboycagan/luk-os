#!/usr/bin/env bash
# Installs every language of the Store's developer page inside the built image, as
# an ordinary user, and runs a program in each. Needs the internet.
set -euo pipefail

# What brew-setup.service does at the first start.
useradd --uid 1000 --home-dir /var/home/test --create-home test
mkdir -p /tmp/homebrew /home/linuxbrew
tar --zstd -xf /usr/share/homebrew.tar.zst -C /tmp/homebrew
cp -R /tmp/homebrew/home/linuxbrew/.linuxbrew /home/linuxbrew
chown -R 1000:1000 /home/linuxbrew

as_person() {
    setpriv --reuid 1000 --regid 1000 --clear-groups env HOME=/var/home/test USER=test \
        LANG=tr_TR.UTF-8 PATH=/usr/bin:/home/linuxbrew/.linuxbrew/bin "$@"
}

run() {
    local name="$1" expected="$2" program="$3" output
    if ! as_person /usr/libexec/lukos-developer install "${name}"; then
        tail -30 /var/home/test/.local/state/lukos-developer.log
        echo "FAIL  ${name} did not install"
        exit 1
    fi
    output="$(cd /var/home/test && as_person bash -euc "${program}" 2>&1)" || true
    if [[ "${output}" != *"${expected}"* ]]; then
        echo "${output}"
        echo "FAIL  ${name} did not run"
        exit 1
    fi
    echo "ok    ${name}"
}

# The single quotes are for the programs, not for this script.
# shellcheck disable=SC2016
{
    run python "Merhaba Deneme!" \
        'echo Deneme | python3 /usr/share/lukos/examples/python/tr/1-merhaba.py; uv --version'
    run node "node 3" 'node -e "console.log(\"node\", 1 + 2)"; npm --version'
    run go "go 3" 'printf "package main\nimport \"fmt\"\nfunc main() { fmt.Println(\"go\", 1+2) }\n" >a.go; go run a.go'
    run rust "rust 3" 'printf "fn main() { println!(\"rust {}\", 1 + 2); }\n" >a.rs; rustc a.rs; ./a
        cargo --version; test -d "$(rustc --print sysroot)/lib/rustlib/src"'
    run java "java 3" 'printf "class A { public static void main(String[] a) { System.out.println(\"java \" + (1 + 2)); } }\n" >A.java; java A.java'
    run csharp "csharp 3" 'mkdir -p cs; cd cs; dotnet new console --force >/dev/null
        printf "System.Console.WriteLine(\"csharp \" + (1 + 2));\n" >Program.cs; dotnet run'
}

extensions="$(as_person code --list-extensions)"
echo "${extensions}"
for extension in ms-python.python golang.go rust-lang.rust-analyzer vscjava.vscode-java-pack \
    ms-dotnettools.csharp; do
    grep -qix "${extension}" <<<"${extensions}" || { echo "FAIL  ${extension} missing"; exit 1; }
done
echo "ok    editor support"

as_person /usr/libexec/lukos-developer remove go
installed="$(as_person /usr/libexec/lukos-developer list)"
if grep -qx go <<<"${installed}" || ! grep -qx python <<<"${installed}"; then
    echo "FAIL  removing go left: ${installed}"
    exit 1
fi
echo "ok    removing one language keeps the others"
