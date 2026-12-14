
# Subtitle Advanced Tool

An interactive command-line toolkit for extracting, converting, cleaning and styling anime subtitles.

Subtitle Advanced Tool helps you extract subtitle tracks from MKV files and process external subtitle files through an interactive terminal interface.

## About the project

This project was born from a simple need: extracting subtitles from downloaded anime episodes and cleaning them up.

Many anime releases include subtitles with fansub-specific styling, karaoke effects, signs, opening and ending lyrics, comments, and other elements that are not always desirable when keeping subtitles for personal use.

Instead of manually processing every subtitle file with different applications, I wanted to bring the most common operations together into a single interactive command-line tool.

The result is Subtitle Advanced Tool: a Bash-based utility that combines FFmpeg, MKVToolNix, fzf and Python to make subtitle extraction and processing easier.

The project is primarily designed for anime subtitle workflows, but it can also be useful for other subtitle files.

## Features

### MKV subtitle extraction
- Browse MKV files in the current directory.
- Display available subtitle tracks.
- Select a subtitle track interactively using fzf.
- Detect the subtitle format and assign an appropriate extension.
- Automatically suggest an episode number based on the filename.
- Choose the output filename.

### Subtitle processing
- Convert subtitle files to ASS.
- Fix subtitle line-break formatting (S-fix).
- Remove unwanted fansub elements (Ass-purifier).
- Apply standardized subtitle styles.
- Clean SDH elements.
- Fix certain punctuation issues.

### Interactive workflow
- Process subtitles immediately after extraction.
- Work with existing subtitle files independently.
- Choose which operation to perform through fzf.

## Requirements

The following tools must be installed:

- Bash
- Python 3
- FFmpeg
- MKVToolNix (`mkvmerge`)
- fzf
- jq
- grep
- sed
- column (provided by util-linux)

Python dependency:

- pysubs2

## Installation

See [INSTALL.md](docs/INSTALL.md) for distribution-specific installation instructions.

Supported installation guides:
- Arch Linux
- Debian and Debian-based distributions
- Fedora

## Usage

1. Open a terminal.
2. Navigate to the directory containing your anime episodes or subtitle files.
3. Run the script:

```bash
bash /path/to/subtitle-advanced-tool.sh
```

Alternatively, after installing it system-wide, you can run:

```bash
subtitle-advanced-tool
```

The application will display an interactive menu.

### Working with a video

Select the video option to browse MKV files in the current directory.

Choose the desired subtitle track, select an output filename and extract it.

### Working with an existing subtitle

Select the subtitle option to browse supported subtitle files in the current directory.

Available operations depend on the subtitle format.

## Output directory

The extraction destination is configured directly in the script.

Find this line:

```bash
OUT_DIR="/home/your-user/Descargas"
```

You can change it to any directory you prefer.

For example:

```bash
OUT_DIR="$HOME/Descargas"
```

## Important notes

- The tool currently searches for video and subtitle files in the current working directory, not recursively.
- Ass-purifier uses heuristic rules. Some legitimate subtitle events, such as signs or stylized text, may also be removed.
- SDH cleanup can remove bracketed descriptions, musical symbols and speaker labels.
- Applying standardized styles changes subtitle appearance and removes some formatting tags.
- Converting a subtitle to ASS currently deletes the original file after a successful conversion. Keep a backup if you want to preserve it.
- The tool has primarily been tested on Arch Linux. Other distributions are documented, but compatibility may vary.

Always keep backups of important subtitle files before processing them.

## License

This project is licensed under the MIT License. See [LICENSE](LICENSE) for details.
