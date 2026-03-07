# 1 Hour Mail - Disposable Email Address Website

A temporary email service website.

## Stitch Design Screens

This project includes UI screens from the **Trash-mail-UI** Stitch project (ID: `12008397168732672960`).  
The project contains **127 screens** covering authentication, admin dashboard, user settings, domain management, payment gateways, support tickets, and more.

### Downloading Screen Assets

Screen images (PNG screenshots) and code (HTML/CSS) can be downloaded from the Stitch API using the provided script.

**Prerequisites:**

- A valid [Stitch API key](https://stitch.withgoogle.com/) or OAuth access token
- `curl` and `jq` installed

**Steps:**

```bash
# Set your API key
export STITCH_API_KEY="your-api-key"

# Run the download script
./fetch-screens.sh
```

Assets are saved to:

- `screens/images/` — PNG screenshots of each screen
- `screens/code/` — HTML/CSS code for each screen

Each file is named by its screen ID (e.g., `0386c9e718dd4a02928bfb65f8cd810d.png`).

### Screen Manifest

See [`screens.json`](screens.json) for the complete list of all 127 screens with their IDs and titles.

### Project Structure

```
├── README.md
├── screens.json          # Screen manifest (IDs and titles)
├── fetch-screens.sh      # Download script for screen assets
└── screens/
    ├── images/           # Screen screenshots (PNG)
    └── code/             # Screen HTML/CSS code
```