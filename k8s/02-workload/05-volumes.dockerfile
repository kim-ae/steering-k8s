FROM debian:trixie-slim

RUN mkdir -p /mnt/files &&  \
    echo "file 1" > /mnt/files/file1.txt && \
    echo "file 2" > /mnt/files/file2.txt
