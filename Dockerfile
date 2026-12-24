FROM alpine:3.24 AS dependencies
WORKDIR /build
COPY example/requirements.txt .
RUN apk add --no-cache python3 py3-pip && \
    python3 -m pip install --no-cache-dir --only-binary=:all: --target /dependencies -r requirements.txt

FROM alpine:3.24
RUN apk upgrade --no-cache && apk add --no-cache python3 ca-certificates
WORKDIR /app
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 PYTHONPATH=/opt/dependencies
COPY --from=dependencies /dependencies /opt/dependencies
COPY example/app.py .
USER 10001:10001
EXPOSE 8080
HEALTHCHECK --interval=15s --timeout=3s --start-period=5s --retries=3 CMD ["python3", "-c", "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8080/health', timeout=2)"]
CMD ["python3", "app.py"]
