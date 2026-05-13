# s3Mounter

A command-line tool for managing and mounting Hetzner Object Storage (S3-compatible) buckets as local filesystems on **macOS**. This tool provides an interactive menu system to easily manage multiple bucket configurations, mount and unmount buckets, and browse your object storage in Finder.

## Features

- **Interactive Menu System**: Terminal interface for managing buckets
- **Multiple Bucket Management**: Store and manage multiple S3 bucket configurations
- **Local Filesystem Access**: Mount buckets using [s3fs-fuse](https://github.com/s3fs-fuse/s3fs-fuse) via [macFUSE](https://macfuse.io/)
- **Secure Credential Storage**: Store access keys in a local configuration file (excluded from git)
- **Dependency Checks**: Verifies Homebrew, macFUSE, and `s3fs`; offers automatic install where possible
- **Hetzner Region Support**: Hetzner Object Storage regions `nbg1`, `fsn1`, `hel1`
- **Finder Integration**: Mounts under `/Volumes` and opens the folder with `open` after mount

## Requirements

- **macOS** (Darwin)
- **Bash**
- **[Homebrew](https://brew.sh/)**
- **macFUSE** and **s3fs** — installed automatically via Homebrew when possible (see notes below)
- Hetzner Object Storage credentials (Access Key and Secret Key)

### About macFUSE and s3fs

Core Homebrew does not ship FUSE-based filesystems like `s3fs` the same way Linux package managers do. On macOS the usual stack is:

1. **macFUSE** (`brew install --cask macfuse`)
2. **s3fs** from the **`gromgit/fuse`** tap (`brew install gromgit/fuse/s3fs-mac`)

The first install of macFUSE often requires you to approve the kernel extension:

**System Settings → Privacy & Security** — allow software from Benjamin Fleischer / macFUSE, then reboot if macOS prompts you.

## Installation

1. Clone the repository:

```bash
git clone <repository-url>
cd s3Mounter
```

2. Make the main script executable:

```bash
chmod +x run.sh
```

3. (Optional) Add to your PATH for easier access:

```bash
# Add to ~/.zshrc or ~/.bashrc
export PATH="$PATH:/path/to/s3Mounter"
```

## Getting Started

### 1. Run the Application

```bash
./run.sh
```

The script will:

- Refuse to run on non-macOS platforms
- Check for dependencies (`s3fs`, macFUSE) and try to install them via Homebrew
- Display the main menu with your configured buckets

### 2. Add Your First Bucket Configuration

From the main menu, select option `0` to add a new bucket connection. You'll be prompted for:

- **Configuration Name**: A friendly name for this bucket (e.g., `my-backups`)
- **Access Key**: Your Hetzner Object Storage access key
- **Secret Key**: Your Hetzner Object Storage secret key
- **Bucket Name**: The name of your S3 bucket
- **Region**: Hetzner region (`nbg1`, `fsn1`, or `hel1`)

Example:

```
Configuration name: my-backups
Access Key: PBOBDACMC48DZK7LORPL
Secret Key: E4xef0RoHO2CN7XJt7GhmVJQz0WjRlsUSpzdUpoX
Bucket Name: backups
Region: fsn1
```

The configuration will be saved to `buckets.conf` in the project directory.

### 3. Mount a Bucket

1. Select your bucket from the main menu (numbered `1`-`N`).
2. Choose option `1. Mount` from the bucket menu.
3. The bucket is mounted under **`/Volumes/[bucket-name]`** (requires `sudo` to create the mount point and run `s3fs`).
4. Finder opens to the mounted directory when the mount succeeds.

### 4. Using a Mounted Bucket

Once mounted you can browse in Finder or use Terminal:

```bash
cd "/Volumes/your-bucket-name"
```

## Usage

### Main Menu Options

- `0`: Add New Bucket Connection
- `1-N`: Select an existing bucket configuration  
  Shows bucket name and mount status (`MOUNTED` / `NOT MOUNTED`).

### Bucket Menu Options (when NOT mounted)

- `1`: Mount the bucket
- `2`: Edit bucket configuration
- `3`: Delete bucket configuration
- `4`: Back to main menu

### Bucket Menu Options (when MOUNTED)

- `1`: Open in Finder (`open`)
- `2`: Unmount the bucket
- `3`: Edit bucket configuration
- `4`: Delete bucket configuration
- `5`: Back to main menu

## Configuration File

Bucket configurations are stored in `buckets.conf` in the project root. The file uses INI-style sections:

```ini
[config-name]
ACCESS_KEY=your-access-key
SECRET_KEY=your-secret-key
BUCKET_NAME=bucket-name
REGION=fsn1
REGION_URL=https://fsn1.your-objectstorage.com
MOUNT_PATH=/Volumes/bucket-name
```

**Security Note**: `buckets.conf` is excluded from git (via `.gitignore`) because it contains secrets. Never commit this file.

## Mount Points

Buckets are mounted under **`/Volumes/[bucket-name]`**, which matches typical macOS volume layout and Finder behavior.

## Unmounting

1. **Menu**: Select the bucket → **Unmount**.
2. **Terminal**: `sudo umount "/Volumes/[bucket-name]"`.

## Troubleshooting

### Permission or mount errors

Mounts use **`sudo`** for `s3fs` and `/Volumes` directory creation. Ensure your account can use `sudo`.

### macFUSE / system extension blocked

Approve macFUSE in **System Settings → Privacy & Security**, then reboot if prompted. Without approval, mounts will fail even if `brew install --cask macfuse` succeeded.

### Mount fails (credentials / endpoint)

- Verify Access Key, Secret Key, region, and bucket name.
- Check network connectivity to `https://<region>.your-objectstorage.com`.

### Install dependencies manually

```bash
brew install --cask macfuse
brew tap gromgit/fuse
brew install gromgit/fuse/s3fs-mac
```

Then approve macFUSE in System Settings and rerun `./run.sh`.

### Permission denied accessing files inside the volume

Ownership of the mount point is set to your user before mount; if issues persist, check Hetzner bucket policies and IAM-style permissions for your keys.

## Project Structure

```
s3Mounter/
├── run.sh                   # Main entry point
├── buckets.conf             # Bucket configurations (gitignored)
├── README.md
└── scripts/
    ├── bucket_menu.sh       # Bucket-specific action menu
    ├── check_dependencies.sh # Standalone dependency check (optional)
    ├── create.sh           # Create new bucket config
    ├── edit.sh             # Edit existing config
    ├── mount.sh            # Mount a bucket
    ├── unmount.sh          # Unmount a bucket
    ├── open.sh             # Open volume in Finder
    ├── remove.sh           # Remove bucket config
    └── utils.sh             # Shared functions
```

## License

MIT License

## Support

For issues or questions, please open an issue on the project repository.
