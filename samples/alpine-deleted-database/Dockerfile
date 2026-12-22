# deletes the package database in a later layer, so that the software is still there but no longer declared
# a scanner that only relies on the database does not report anything
FROM alpine:3.25.1@sha256:deacde40308b959536d03736c06b3d40e090189155a25fe244ec5c606cf9dc2e
RUN test -f /lib/apk/db/installed \
  && rm -r /lib/apk/db \
  && command -v busybox
CMD ["sleep", "3600"]
