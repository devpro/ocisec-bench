# removes a package in a later layer, so that its files and its entry in the package database only remain in the first layer
# a scanner that reads the final content of the image does not report it anymore
FROM alpine:3.25.1@sha256:deacde40308b959536d03736c06b3d40e090189155a25fe244ec5c606cf9dc2e
# excludes the package by name, because apk installs it again as long as busybox and libssl3 are present
# needs no repository, so the content of the image only depends on the base image
RUN apk add --no-network --repositories-file /dev/null '!ssl_client' \
  && ! apk info --installed ssl_client \
  && ! command -v ssl_client
CMD ["sleep", "3600"]
