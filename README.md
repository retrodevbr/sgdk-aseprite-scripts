# SGDK Aseprite Scripts

A collection of Aseprite scripts designed to optimize sprites for Sega Genesis/Mega Drive development using SGDK (Sega Genesis Development Kit).

## Overview

These scripts help prepare pixel art for the Sega Genesis hardware by quantizing colors to the console's native 9-bit RGB palette (512 colors total, with each channel having 8 discrete levels: 0, 49, 87, 119, 146, 174, 206, 255).

**Usage:**
1. In Aseprite, go to `File > Scripts > Open Scripts Folder`
2. Copy all `.lua` files to this folder
3. Restart Aseprite or use `File > Scripts > Rescan Scripts Folder`
4. Open your sprite in Aseprite
5. Run the script via `File > Scripts...`
6. Configure options in the dialog
7. Click OK

## Scripts

### 1. compress-sprite.lua

Quantizes all colors in your sprite to the Sega Genesis palette using perceptually-accurate color matching.

**Features:**
- Two quantization methods:
  - **OKLAB** (recommended): Perceptually uniform color space for better visual results
  - **RGB**: Euclidean distance in RGB space
- Processes all visible, editable image layers
- Preserves transparency
- Includes caching for improved performance

### 2. compressed-degrade.lua

Creates smooth color gradients optimized for the Sega Genesis palette.

**Features:**
- Generate gradients between two colors
- Two gradient methods:
  - **OKLAB**: Perceptually uniform gradients
  - **RGB**: Linear interpolation in RGB space
- Automatically quantizes gradient colors to Genesis palette
- Configurable number of steps (2-16)
- Removes duplicate colors after quantization
- Inserts gradient into palette at position 65 (index 64)

### 3. new-palette-from-sprite.lua

Extracts and organizes colors from your sprite into an optimized palette.

**Features:**
- Creates new palette from sprite colors (up to 256 colors)
- Sorts palette by luminance first
- Then sorts by hue for better organization
- Preserves transparent color at index 0 if present
- Uses perceptually-accurate calculations (relative luminance, HSV)


## Sega Genesis Color Palette

The Sega Genesis uses a 9-bit RGB color system (3 bits per channel), resulting in 512 possible colors. Each color channel can have one of 8 values:

| Level | Decimal | Hex |
|-------|---------|-----|
| 0     | 0       | $0  |
| 1     | 49      | $31 |
| 2     | 87      | $57 |
| 3     | 119     | $77 |
| 4     | 146     | $92 |
| 5     | 174     | $AE |
| 6     | 206     | $CE |
| 7     | 255     | $FF |

## Requirements

- Aseprite 1.2.x or higher
- Sprites should be in RGB color mode

## License

These scripts are provided as-is for use in Sega Genesis/Mega Drive development projects.

## Contributing

Feel free to submit issues, fork the repository, and create pull requests for any improvements.

