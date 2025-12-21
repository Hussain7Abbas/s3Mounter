# s3Mounter

A command-line tool for managing and mounting Hetzner Object Storage (S3-compatible) buckets as local filesystems on Linux. This tool provides an interactive menu system to easily manage multiple bucket configurations, mount/unmount buckets, and access your object storage as if it were a local directory.

## Features

- 🔧 **Interactive Menu System**: Easy-to-use terminal interface for managing buckets
- 📦 **Multiple Bucket Management**: Store and manage multiple S3 bucket configurations
- 🗂️ **Local Filesystem Access**: Mount buckets as local directories using `s3fs-fuse`
- 🔐 **Secure Credential Storage**: Store access keys securely in a configuration file (excluded from git)
- 🚀 **Auto Dependency Installation**: Automatically checks and installs required dependencies
- 🌍 **Hetzner Region Support**: Supports all Hetzner Object Storage regions (nbg1, fsn1, hel1)
- 📁 **File Manager Integration**: Automatically opens mounted buckets in your default file manager

## Requirements

- Linux (tested on Fedora/RHEL-based distributions)
- Bash shell
- `s3fs-fuse` (automatically installed if missing)
- Hetzner Object Storage credentials (Access Key and Secret Key)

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
# Add to ~/.bashrc or ~/.zshrc
export PATH="$PATH:/path/to/s3Mounter"
```

## Getting Started

### 1. Run the Application

```bash
./run.sh
```

The script will:

- Check for dependencies (`s3fs-fuse`)
- Install them automatically if missing (requires sudo)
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

1. Select your bucket from the main menu (numbered 1-N)
2. Choose option `1. Mount` from the bucket menu
3. The bucket will be mounted to `/mnt/[bucket-name]`
4. Your file manager will automatically open to the mounted directory

### 4. Using a Mounted Bucket

Once mounted, you can:

- Browse files using your file manager
- Access files from the command line: `cd /mnt/[bucket-name]`
- Copy, move, and delete files as if they were local
- Use any standard Linux file operations

## Usage

### Main Menu Options

- `0`: Add New Bucket Connection
- `1-N`: Select an existing bucket configuration
  - Shows bucket name and mount status (MOUNTED/NOT MOUNTED)

### Bucket Menu Options (when NOT mounted)

- `1`: Mount the bucket
- `2`: Edit bucket configuration
- `3`: Delete bucket configuration
- `4`: Back to main menu

### Bucket Menu Options (when MOUNTED)

- `1`: Open in file manager
- `2`: Unmount the bucket
- `3`: Edit bucket configuration
- `4`: Delete bucket configuration
- `5`: Back to main menu

## Configuration File

Bucket configurations are stored in `buckets.conf` in the project root. The file format uses INI-style sections:

```ini
[config-name]
ACCESS_KEY=your-access-key
SECRET_KEY=your-secret-key
BUCKET_NAME=bucket-name
REGION=fsn1
REGION_URL=https://fsn1.your-objectstorage.com
MOUNT_PATH=/mnt/bucket-name
```

**⚠️ Security Note**: The `buckets.conf` file is excluded from git (via `.gitignore`) as it contains sensitive credentials. Always keep your credentials secure and never commit this file to version control.

## Mount Points

Buckets are automatically mounted to `/mnt/[bucket-name]` where `[bucket-name]` is the actual bucket name you configured. For example, if your bucket is named `my-backups`, it will be mounted at `/mnt/my-backups`.

## Unmounting

You can unmount a bucket in two ways:

1. **Via the menu**: Select the bucket → Choose "Unmount"
2. **Via command line**: `sudo umount /mnt/[bucket-name]`

## Troubleshooting

### Permission Denied Errors

If you encounter permission errors when accessing mounted buckets, ensure the mount point has the correct ownership:

```bash
sudo chown -R $USER:$USER /mnt/[bucket-name]
```

### Mount Fails

Common reasons for mount failures:

- Invalid credentials (double-check your Access Key and Secret Key)
- Incorrect region URL
- Network connectivity issues
- Bucket doesn't exist or you don't have access

Check the error messages for more details.

### s3fs-fuse Installation Issues

If automatic installation fails, install manually:

```bash
# Fedora/RHEL
sudo dnf install s3fs-fuse

# Debian/Ubuntu
sudo apt-get install s3fs
```

## Project Structure

```
s3Mounter/
├── run.sh                  # Main entry point
├── buckets.conf           # Bucket configurations (gitignored)
├── README.md              # This file
└── scripts/
    ├── bucket_menu.sh     # Bucket-specific action menu
    ├── check_dependencies.sh  # Dependency checker
    ├── create.sh          # Create new bucket config
    ├── edit.sh            # Edit existing config
    ├── list.sh            # List all configs
    ├── mount.sh           # Mount a bucket
    ├── unmount.sh         # Unmount a bucket
    ├── open.sh            # Open bucket in file manager
    ├── remove.sh          # Remove bucket config
    └── utils.sh           # Shared utility functions
```

## License

MIT License

## Support

For issues or questions, please open an issue on the project repository.
