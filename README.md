# Peridio Daemon

## Configuring

Peridiod is configured via a json formatted file on the filesystem. The location of the file defaults to `$XDG_CONFIG_HOME/peridio/peridio-config.json`. if `$XDG_CONFIG_HOME` is not set the default path is `$HOME/.config/peridio/peridio-config.json`. This file location can be overwritten by setting `PERIDIO_CONFIG_FILE=/path/to/peridio.json`. The peridiod configuration has the following top level keys:

* `version`: The configuration version number. Currently this is 1.
* `device_api`: Configuration for the device api endpoint
  * `certificate_path`: Path to the device api ca certificate.
  * `url`: The peridio server device api URL.
  * `verify`: Enable client side ssl verification for device api connections.
* `fwup`: Keys related to the use of fwup for the last mile.
  * `devpath`: The block storage device path to use for applying firmware updates.
  * `public_keys`: A list of authorized public keys used when verifying update archives.
* `remote_shell`: Enable or disable the remote console feature.
* `node`: Node configuration settings
  * `key_pair_source`: Options are `file`, `uboot-env`, `pkcs11`. This determines the source of the identity key information.
  * `key_pair_config`: Different depending on the `key_pair_source`
  
    `key_pair_source: file`:
      * `private_key_path`: Path on the filesystem to a PEM encoded private key file.
      * `certificate_path`: Path on the filesystem to a PEM encoded x509 certificate file.
      
    `key_pair_source: uboot-env`:
      * `private_key`: The key in the uboot environment which contains a PEM encoded private key.
      * `certificate`: The key in the uboot environment which contains a PEM encoded x509 certificate.
      
    `key_pair_source: pkcs11`:
      * `key_id`: The `PKCS11` URI used to for private key operations.
        Examples:
        ATECCx08 TNG using CryptoAuthLib: `pkcs11:token=MCHP;object=device;type=private`
      * `cert_id`: The `PKCS11` URI used for certificate operations.
        Examples:
        ATECCx08 TNG using CryptoAuthLib: `pkcs11:token=MCHP;object=device;type=cert`

More information about certificate auth can be found in the [Peridio Documentation](docs.peridio.com)

### Example Configurations

#### Common

```json
{
  "version": 1,
  "device_api": {
    "certificate_path": "/etc/peridiod/peridio-cert.pem",
    "url": "device.cremini.peridio.com",
    "verify": true
  },
  "fwup": {
    "devpath": "/dev/mmcblk1",
    "public_keys": ["I93H7n/jHkfNqWik9uZf82Vi/HJuZ24EQBJnAtj9svU="]
  },
  "remote_shell": true,
  "node": {
    // ... see Node Configuration
  }
}
```

#### Node Configurations

Filesystem

```json
"key_pair_source": "file",
"key_pair_config": {
  "private_key_path": "/etc/peridiod/device-key.pem",
  "certificate_path": "/etc/peridiod/device.pem"
}
```

U-Boot Environment

```json
"key_pair_source": "uboot-env",
"key_pair_config": {
  "private_key": "peridio_identity_private_key",
  "certificate": "peridio_identity_certificate"
}
```

PKCS11 Identity using ATECC608B TrustAndGo

```json
"key_pair_source": "pkcs11",
"key_pair_config": {
  "key_id": "pkcs11:token=MCHP;object=device;type=private",
  "cert_id": "pkcs11:token=MCHP;object=device;type=cert"
}
```
## How to determine the Peridio firmware update size aka “delta” size.

The following is based on reviewing the delta [creation source code](https://github.com/verypossible/nerves_hub_web/blob/9c7e1fbb5232a43ee2706cd2a6b39a30fcb7dfed/apps/nerves_hub_web_core/lib/nerves_hub_web_core/firmwares/delta_updater/default.ex#L52) used by Peridio.

### Prerequisites
* This has only been run locally on a MacBook with an Apple processor and an Ubuntu Linux machine.

* [xdelta](https://github.com/jmacd/xdelta) installed.

* The 2 Nerves generated .fw files to be compared.

    * The desired download delta will depend on the firmware currently on an IoT board and the new firmware to be deployed. Older versions of firmware on a     board will result in downloading larger deltas. Since we want to minimize deltas, we should avoid big steps in firmware version deployments by using Peridio Deployments which are constrained to a particular current version to updated version. For example, if a device is on 3.0.2 and we want to update it to 4.4.1, deployments should be created which go from 3.0.2 → 3.3.0, 3.3.0 → 4.4.1. Which are the 2 releases after 3.0.2. Going straight from 3.0.2 → 4.4.1 will have a much bigger delta, meaning a bigger download, meaning more time required to download and so more opportunities for timeouts, restarts, and failures.

### For macOS (Apple processors):

Perform the following steps:

1.`brew install xdelta`

  a.Executable should be at `/opt/homebrew/Cellar/xdelta/{version#}/bin/xdelta3`

2.Getting the firmware versions. One can either build each version locally by changing to the specific branch and building a release for Prod (the easier option for the release candidate image). Or downloading the desired version from Peridio (the easier option for released firmware). 

  a.Choose a directory to use for holding the images to be compared.

  b.Download a released version from Peridio. 

  c.Move the `.fw ` image to the delta comparison folder and rename from `{UUID}.fw` to `{ASCII version}.img` to make it easier to reference and for xdelta to recognize the file type.

  d.Copy the release candidate from `{repo path}/blofeld_iot_firmware/_build/imx6_prod/nerves/images/blofeld_firmware.fw` to the delta comparison folder and rename to `{ASCII version}.img`

3.Run `{xdelta bin path}/xdelta3 -A -S -f -s {old_version}.img {update_version}.img {delta_file_name}.img`

4.The delta size is the file size of the `{delta_file_name}.img`. This is what would be downloaded for an update from old_version to update_version.

### For Ubuntu Linux:

Perform the following steps:

1.Install xdelta: `sudo apt install xdelta3`
    a.The executable will typically be installed in `/usr/bin/xdelta3`, and user can verify the installation with: `xdelta3 --version`

2.Getting the firmware versions:

  a. Choose a directory to use for holding the images to be compared.

  b. Download a released version from Peridio or build the desired version locally.

  c. Move the .fw image to the delta comparison folder and rename it from `{UUID}.fw` to `{ASCII version}.img` to make it easier to reference and for xdelta to recognize the file type.

  d. Copy the release candidate from `{repo path}/blofeld_iot_firmware/_build/imx6_prod/nerves/images/blofeld_firmware.fw` to the delta comparison folder and rename to `{ASCII version}.img`.

3.Running the xdelta command:

After downloading or building the necessary firmware images, run the following command in the terminal to generate the delta file:
`xdelta3 -A -S -f -s {old_version}.img {update_version}.img {delta_file_name}.img`
Replace `{old_version}.img`, `{update_version}.img`, and `{delta_file_name}.img` with the appropriate filenames for your setup.

4.Delta size:

The delta size is the file size of the `{delta_file_name}.img`. This is the file that would be downloaded to update from the old version to the update version.



### Example:

In Mac, Determining the delta from 4.4.1 → 4.4.2 = 55 KB

`/opt/homebrew/Cellar/xdelta/3.1.0/bin/xdelta3 -A -S -f -s 4_4_1_vscode_prod/data/rootfs.img 4_4_2_vscode_prod/data/rootfs.img delta_41_42.img`

In Ubuntu, the command would look the same:

`xdelta3 -A -S -f -s 4_4_1_vscode_prod/data/rootfs.img 4_4_2_vscode_prod/data/rootfs.img delta_41_42.img`


### Sample Deltas

* 2.0.1 → 3.0.2 = 761 KB

* 3.0.2 → 3.3.3 = 366 KB

* 3.3.3 → 4.4.1 = 6.4 MB

* 4.4.1 → 4.4.2 = 55 KB

* 4.4.2 → 4.4.3 RC = 86 KB