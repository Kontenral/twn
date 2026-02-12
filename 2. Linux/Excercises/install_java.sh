#!/usr/bin/env bash
# Install Java 17

if [[ $EUID -ne 0 ]]; then
  echo "Run as root"
  exit 1
fi

JAVA_VERSION=$(java -version 2>&1 | head -n 1 | cut -d '"' -f 2 | cut -d '.' -f 1)

if [[ "$JAVA_VERSION" -ge 17 ]]; then
    echo "Java is already installed: $(java -version 2>&1 | head -n 1)"
else
    echo "Installing Java 17..."
    apt update &>/dev/null
    apt install -y openjdk-17-jdk-headless &>/dev/null
    if [[ $(java -version 2>&1 | head -n 1 | cut -d '"' -f 2 | cut -d '.' -f 1) -ge 17 ]]; then
        echo "Java 17 was installed"
    else
        echo "There was error installing java 17"
        exit 1
    fi
fi