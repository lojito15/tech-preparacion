# TECH · Preparación tecnológica V01 · versiones fijadas y huellas SHA-256 de las descargas.
# Lo cargan los instaladores; no se ejecuta directamente. Mismas versiones en macOS, Linux y Codespaces.
# Fuente de las versiones: entorno verificado de candidate v03 (requirements-v02.lock.txt, Temurin 21.0.13.1, Python 3.13.14).

TECH_VERSION_PREPARACION="V01"
TECH_KERNEL_NOMBRE="tech-v02"                                   # el mismo que usan los cuadernos de candidate v03 y v04
TECH_KERNEL_TITULO="TECH (Python 3.13 · Spark 4.2.1)"

# Python 3.13.14 portátil (python-build-standalone, publicación 20260805). Solo se descarga si no hay un Python 3.13.14 reutilizable.
TECH_PY_VERSION="3.13.14"
TECH_PY_BASE_URL="https://github.com/astral-sh/python-build-standalone/releases/download/20260805"
TECH_PY_FILE_aarch64_darwin="cpython-3.13.14+20260805-aarch64-apple-darwin-install_only.tar.gz"
TECH_PY_SHA_aarch64_darwin="b0ead4fbac288282c0806412103038789e0b2c79e45ff95758bb11761f6d3b0e"
TECH_PY_FILE_x86_64_darwin="cpython-3.13.14+20260805-x86_64-apple-darwin-install_only.tar.gz"
TECH_PY_SHA_x86_64_darwin="06ee9ff124b93ec38b160285e2fd640ae12e35559f9d6b2218b6c4b7409926a4"
TECH_PY_FILE_aarch64_linux="cpython-3.13.14+20260805-aarch64-unknown-linux-gnu-install_only.tar.gz"
TECH_PY_SHA_aarch64_linux="4777d7df2edb47b96e53abad5e1b9df1b2a1a9b2f7bdba12b5c0122163b3fed9"
TECH_PY_FILE_x86_64_linux="cpython-3.13.14+20260805-x86_64-unknown-linux-gnu-install_only.tar.gz"
TECH_PY_SHA_x86_64_linux="9f9ebf776b2d4913fe5a91508ab42e6ce17d266138f76a7782c05fa1c3cba1d1"

# Java: Eclipse Temurin 21.0.13.1+2 (JDK). Solo se descarga si no hay un Java 21 reutilizable.
TECH_JDK_VERSION="21.0.13.1+2"
TECH_JDK_BASE_URL="https://github.com/adoptium/temurin21-binaries/releases/download/jdk-21.0.13.1%2B2"
TECH_JDK_FILE_aarch64_darwin="OpenJDK21U-jdk_aarch64_mac_hotspot_21.0.13.1_2.tar.gz"
TECH_JDK_SHA_aarch64_darwin="48067f2b7c958ed104a9d8a5749be7d25220b0a356b4d2d1bcfaab3e16ad0b14"
TECH_JDK_FILE_x86_64_darwin="OpenJDK21U-jdk_x64_mac_hotspot_21.0.13.1_2.tar.gz"
TECH_JDK_SHA_x86_64_darwin="1b5eff1741bb83d32e2e19aade71452bb42e40f047c01d3e178d438304c9a26d"
TECH_JDK_FILE_aarch64_linux="OpenJDK21U-jdk_aarch64_linux_hotspot_21.0.13.1_2.tar.gz"
TECH_JDK_SHA_aarch64_linux="8c72816a6b308842d5ed1f13e5826b69c567da4784f7238d7e800efa71fe54b1"
TECH_JDK_FILE_x86_64_linux="OpenJDK21U-jdk_x64_linux_hotspot_21.0.13.1_2.tar.gz"
TECH_JDK_SHA_x86_64_linux="bb8a93f9ae6e7a693b2b721e85dbeff26ae1a77447985a8d7afcdd9c7cf6222e"
