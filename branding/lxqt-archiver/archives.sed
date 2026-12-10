# lxqt-archiver's desktop file: named for what it does, and only the types that
# the tools in the image open (tar, gzip, bzip2, xz, zstd, bsdtar, 7-Zip
# without its RAR code).
1,/^\[Desktop Action/{
  s/^Name=.*/Name=Archives/
  /^Name\[/d
  /^GenericName/d
  s/^Comment=.*/Comment=Open, unpack and make zip, 7z and tar files (LXQt Archiver)/
  /^Comment\[/d
  s#application/\(x-ace\|x-alz\|x-cbr\|x-lrzip\|x-lrzip-compressed-tar\|x-lzop\|x-lzop-compressed-tar\|x-ms-dos-executable\|x-rar\|x-rar-compressed\|vnd.rar\|x-rzip\|x-stuffit\|x-zoo\|x-lz4\|x-lz4-compressed-tar\|x-lzip\|x-lzip-compressed-tar\|x-gzpostscript\);##g
}
