# Firmware do Moto G7 Play (channel)

Arquivos de firmware do channel (GPU Adreno `a506_zap`/`a530`/`a540`,
vídeo `venus` e Wi-Fi `wcnss`/`WCNSS_*`), para instalar em:

```
/lib/firmware/qcom/msm8953/motorola/channel/
```

## Download

O pacote `firmware-motorola-channel.zip` está na seção
**Releases** deste repositório. Ele contém os 37 arquivos de
firmware na raiz do zip (sem pasta intermediária).

Confira a integridade depois de baixar:

```sh
sha256sum firmware-motorola-channel.zip
40e551f20ce13a44e1dd9a8a594958818e16a76456adba0c48a52e21376b3811  firmware-motorola-channel-master.zip
```

e compare com o sha256 publicado na release.

## Instalação

No dispositivo, como root (ou com `sudo`/`doas`):

```sh
sudo mkdir -p /lib/firmware/qcom/msm8953/motorola/channel
sudo unzip -o firmware-motorola-channel.zip \
    -d /lib/firmware/qcom/msm8953/motorola/channel/
ls /lib/firmware/qcom/msm8953/motorola/channel/
```

Reinicie depois de instalar, para os drivers carregarem o firmware
desde o início do boot.

## Aviso

Estes são arquivos de firmware proprietários da Qualcomm/Motorola,
extraídos do firmware original do aparelho. Eles **não** são
cobertos pelas licenças de código aberto deste repositório
(GPL/BSD/ISC) e são redistribuídos aqui apenas para permitir o uso
do hardware no Linux mainline, como fazem outros ports. Todos os
direitos pertencem aos respectivos donos.

