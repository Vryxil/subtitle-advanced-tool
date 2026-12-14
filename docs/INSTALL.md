
# Installation Guide

This guide explains how to install Subtitle Advanced Tool and its dependencies on Arch Linux, Debian-based distributions and Fedora.

## 1. Arch Linux

Arch Linux is the primary testing environment for this project.

### Install system dependencies

```bash
sudo pacman -S --needed ffmpeg mkvtoolnix-cli fzf jq grep sed util-linux python
```

### Install pysubs2

The Python library can be installed from the AUR:

```bash
yay -S python-pysubs2
```

If you use another AUR helper, replace `yay` with your preferred one.

Alternatively, you can install it through pip in an isolated Python environment. See the alternative Python installation section below.

## 2. Debian and Debian-based distributions

This includes Debian, Ubuntu and compatible distributions.

### Update package lists

```bash
sudo apt update
```

### Install system dependencies

```bash
sudo apt install ffmpeg mkvtoolnix fzf jq grep sed util-linux python3
```

### Install pysubs2

On Debian versions that provide the package:

```bash
sudo apt install python3-pysubs2
```

If the package is unavailable in your distribution version, use the alternative Python installation method below.

## 3. Fedora

### Install system dependencies

```bash
sudo dnf install ffmpeg-free mkvtoolnix fzf jq grep sed util-linux python3 python3-pip python3-virtualenv
```

Note: Depending on your Fedora repositories and configuration, FFmpeg may be provided through a different package source. Make sure the `ffmpeg` executable is available.

### Install pysubs2

You can use the isolated Python environment described below.

## 4. Alternative Python installation using pip

If your distribution does not provide `pysubs2` as a system package, you can install it using a Python virtual environment.

Create an environment:

```bash
python3 -m venv ~/.local/share/subtitle-advanced-tool-venv
```

Install the dependency:

```bash
~/.local/share/subtitle-advanced-tool-venv/bin/pip install -r requirements.txt
```

For this method, the script must use the Python interpreter inside that environment.

In the main script, replace the Python invocations:

```bash
python3 -c '
```

and:

```bash
python3 - "$IN_FILE" "$OUT_DIR_PATH" "$PURIFICAR" "$ESTILOS" "$SDH" "$FIX_PUNCT" << 'EOF'
```

with the following approach:

Define this variable near the beginning of the script:

```bash
PYTHON="${PYTHON:-python3}"
```

Then use `"$PYTHON"` instead of `python3` in both locations.

Run the script with:

```bash
PYTHON="$HOME/.local/share/subtitle-advanced-tool-venv/bin/python" bash subtitle-advanced-tool.sh
```

This keeps the Python dependency isolated from system packages.

## 5. Install the script system-wide

You can place the script in `/usr/local/bin/` to run it from any directory.

First, make sure the script has the correct filename:

```bash
mv subtitle-advanced-tool.sh subtitle-advanced-tool
```

Make it executable:

```bash
chmod +x subtitle-advanced-tool
```

Copy it to `/usr/local/bin/`:

```bash
sudo install -m 755 subtitle-advanced-tool /usr/local/bin/subtitle-advanced-tool
```

Now you can launch it from any directory:

```bash
subtitle-advanced-tool
```

### Updating the script

Whenever you download a newer version, repeat the installation command:

```bash
sudo install -m 755 subtitle-advanced-tool /usr/local/bin/subtitle-advanced-tool
```

### Removing the system-wide installation

```bash
sudo rm /usr/local/bin/subtitle-advanced-tool
```

## 6. Running the application

Navigate to the directory containing your files:

```bash
cd /path/to/anime/folder
```

Start the application:

```bash
subtitle-advanced-tool
```

The program will search for MKV files and supported subtitle files in the current directory.

## 7. Configuration

The output directory for extracted subtitles is configured in the main Bash script.

Find:

```bash
OUT_DIR="/home/your-user/Descargas"
```

Change it to your preferred destination.

For example:

```bash
OUT_DIR="$HOME/Descargas"
```

The directory will be created automatically if it does not exist.

## Troubleshooting

### Command not found

Make sure all system dependencies are installed and available in your PATH.

### Missing pysubs2

Make sure the Python interpreter used by the script has access to the `pysubs2` library.

### No files appear in fzf

Make sure you are running the program from the directory containing your MKV or subtitle files.

### Permission denied

Make sure the script is executable:

```bash
chmod +x subtitle-advanced-tool
```
