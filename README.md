# Linux para Motorola Moto G7 Play (channel) — kernel mainline

Projeto de Jenivaldo, do grupo [Nura Ports Motorola](https://t.me/nura_ports).

> **Estado: em desenvolvimento.** Este é um projeto derivado, muito
> modificado e personalizado, mantido por Jenivaldo como parte do
> Nura Ports Motorola. **Não** é um lançamento oficial do projeto
> original nem do postmarketOS.

## Sobre o port

Este repositório contém um port de Linux mainline para o Motorola
Moto G7 Play (codinome **channel**, SDM632), com uma device tree
(DTS) própria, bem diferente da do projeto base, e os drivers
necessários para o aparelho.

Os scripts **detectam o kernel que está rodando no dispositivo**
(`uname -r`) e baixam/preparam exatamente esse kernel, em vez de
fixar uma versão só. A versão testada por mim é a **7.0.9**
(`7.0.9-msm8953`); os módulos compilados só carregam em um kernel
com o mesmo `vermagic`.

## Imagem pronta: ainda não

Por enquanto **não disponibilizo imagem pronta** deste port. Não há
download de `.img` nem de módulos `.ko` neste repositório.

Existem imagens genéricas `qcom-msm8953` (edge e main) que podem ser
baixadas, mas atenção: mesmo com o lk2nd do channel e o dtbo do
projeto lk2nd feito para o channel, **a imagem não inicia a partir
da userdata** no Moto G7 Play. O motivo é que não há uma DTB do
channel no `/boot` dessas imagens — só há DTBs do Moto G7 Power
(ocean) e de outros Moto G7. É esse o problema que este projeto
trabalha para resolver, com a DTS própria do channel.

## Estado do hardware

Funcionando:

- Wi-Fi
- Bluetooth
- Tela e touchscreen
- Bateria
- GPU (básica)

Parcialmente:

- Alto-falante / conector P2 (3,5 mm)
- Porcentagem de carga da bateria

Ainda não funciona:

- Drivers completos de GPU
- Modem / rádio
- GPS

Problema conhecido: em uma imagem recém-instalada do postmarketOS, o
Wi-Fi não funciona até instalar o `wcn36xx.ko` — veja
[MODULES.md](MODULES.md).

## Estrutura do repositório

```
.
├── compile.sh    Script principal (menu e comandos)
├── scripts/      Scripts auxiliares (env, download, prepare, dtb...)
├── dts/          Device tree do channel
├── drivers/      Código-fonte dos drivers
├── configs/      Cópia da .config do dispositivo (gerada pelo prepare)
├── patches/      Patches sobre a base
├── pmaports/     Empacotamento postmarketOS
├── MODULES.md    Módulos do kernel e a correção do Wi-Fi
├── LICENSES/     Textos das licenças
└── CREDITS.md    Créditos e agradecimentos
```

## Como compilar

Tudo passa pelo `compile.sh` da raiz. Sem argumentos, ele abre um
menu interativo:

```sh
./compile.sh            # menu
./compile.sh deps       # instala as dependências de compilação
./compile.sh download   # baixa o kernel igual ao do dispositivo
./compile.sh prepare    # copia a .config do dispositivo p/ a árvore
./compile.sh dtb        # compila a device tree (.dtb)
```

### Módulos (drivers)

Build, backup, instalação e restauração são por módulo ou para
todos de uma vez:

```sh
./compile.sh build   wcn36xx
./compile.sh build   drv2624
./compile.sh build   panel-motorola-channel-569-djn
./compile.sh build   all

./compile.sh backup  wcn36xx     # backup só dele
./compile.sh backup  all         # backup de todos os instalados

./compile.sh install wcn36xx     # cataloga o antigo e instala o novo
./compile.sh restore wcn36xx     # restaura o backup mais novo
./compile.sh list                # módulos, caminhos e backups
```

Ao instalar um driver novo, o módulo antigo é guardado antes em uma
pasta catalogada, e dá para restaurar depois:

```
backups/modules/<kernel>/<módulo>/<data-hora>/
    <módulo>.ko
    metadata.txt    (caminho original, sha256, vermagic, motivo)
```

O restore também cataloga o módulo atual antes de voltar o antigo,
então é possível desfazer. A pasta `backups/` é local e não vai para
o Git.

Módulos com código-fonte em `drivers/` (compiláveis): `wcn36xx`,
`drv2624` e `panel-motorola-channel-569-djn`. Os outros módulos do
port (`novatek-nvt-ts`, `tas2560`, `venus-core`, `venus-dec`,
`venus-enc`) entram no backup/instalação/restauração.

## Créditos

Este projeto é baseado no **moto-g7-play-mainline, de harbefas**:
https://github.com/harbefas/moto-g7-play-mainline

Ele foi muito modificado e personalizado por Jenivaldo, incluindo
uma DTS diferente. Veja [CREDITS.md](CREDITS.md) para a lista
completa de créditos dos projetos de origem.

## Licença

Valem as licenças de cada arquivo (cabeçalhos SPDX), seguindo o
projeto base:

- Device tree (DTS): **BSD-3-Clause**
- Drivers do kernel: **GPL-2.0-only**, exceto onde o arquivo indicar
  outra licença (por exemplo, o Makefile do `wcn36xx` é ISC)

Veja a pasta [LICENSES/](LICENSES/). Os avisos de copyright e os
cabeçalhos SPDX originais devem ser preservados em todos os arquivos.

## Contato

Telegram: https://t.me/nura_ports

