# Nodo

Nodo is a Debian appliance for when the network is gone. One installer turns a PC into a local console: an offline chat model, a searchable library, a map, and short answers over radio. Nothing here needs a cloud account.

The page is served on the computer's existing network card, at `http://<this-machine>/`. A Wi-Fi access point is optional. The chat stays on that same page. The model is not exposed on its own port.

## What you can do

- The owner sets a password on the machine and writes down a recovery code. There is no email reset.
- A neighbor can ask to enter. The owner accepts or refuses each device.
- **LLMs** is a normal conversation with one local model. The model is chosen from the machine's memory. A chat can stay in the tab or be saved on disk. The Settings page shows how much disk is free.
- **Library** lists the imported texts. Search, open one, and read it. It is separate from the chat.
- **Map** is an offline OpenStreetMap cut, with street names. A Meshtastic node is marked only if that radio sent a position.
- **Messages** is the owner's inbox. Set the Meshtastic name and the Bitchat name there. Direct messages to this machine show up in that list.
- A message that starts with `/ai`, on Meshtastic or Bitchat, is asked of the same local model. The reply goes back to the sender. A long reply is split into pieces of about 220 bytes. Each `/ai` is one question: the model does not remember the previous one. If a second `/ai` arrives while the model is still answering, that person is told to send it again.
- Fullscreen at boot can be turned off in Settings. The page stays available either way.

## What this is not

Meshtastic and Bitchat are not an off-grid internet. They carry short text. They cannot open this console. The model is not a clinician, and a reply about health or water is not medical advice.

Bitchat on this machine is a terminal client over Bluetooth. It reaches phones nearby, or further only if other phones relay. Meshtastic needs a LoRa radio on this computer and one for each person, on the same channel.

## Hardware

| Want | Need |
| --- | --- |
| Console, model, library, map | The computer and its normal network card |
| Meshtastic, including `/ai` | A LoRa radio plugged into this computer, and one for the other person |
| Bitchat, including `/ai` | Bluetooth on this computer, and the other person's phone nearby |
| Fullscreen at boot | A screen on the computer |
| Wi-Fi hotspot named Nodo | Only if you ask for it, and only if an adapter can be an access point |

FM and GPS are shown in the Radio tab. They stay quiet until a USB receiver is plugged in.

## Install

Debian 12 or 13, as root. Do not run it on a machine you cannot spare: it installs services and can download tens of gigabytes.

```sh
sudo ./install.sh
```

The script asks which model, which library, and which map rectangle to keep. It prints a recommendation from the free memory and free disk before it downloads. `--yes` takes the recommendation and skips the map and the Wi-Fi. `--check` prints the plan and changes nothing.

After it is installed, pull new files and refresh the programs without downloading the model or the library again:

```sh
sudo ./install.sh --update
```

Remove Nodo and leave Debian in place:

```sh
sudo ./install.sh --uninstall
```

The owner password is stored in the browser. Clear the site data for that address or the old lock screen remains.

## Why Debian

Nodo is an appliance, not a desktop. Debian stable changes slowly and does not pull this in through snap. Ubuntu Server would boot. It is not a better base for this, and the script is written for Debian.

## In this repository

| Path | What it is |
| --- | --- |
| `install.sh` | The only installer. Also `--update`, `--check`, and `--uninstall` |
| `install/www/index.html` | The console that is copied onto the machine |
| `install/nodo-portal.py` | The local API: chat, library, map nodes, inbox, disk |
| `install/nodo-mesh-ai.py` | Meshtastic listener for `/ai` and direct messages |
| `install/nodo-bitchat.py` | Bitchat listener for `/ai` and direct messages |

## Language

The installer and the console are in English.

## Notes

Some library sources are non-commercial, including iFixit. Do not sell an image that still contains them. The Bitchat program installed here is an unofficial terminal client, not the phone app.
