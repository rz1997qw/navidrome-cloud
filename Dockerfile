FROM deluan/navidrome:latest
USER root
RUN apk add --no-cache rclone ca-certificates bash
COPY start.sh /start.sh
RUN chmod +x /start.sh
EXPOSE 4533
ENTRYPOINT ["/start.sh"]
