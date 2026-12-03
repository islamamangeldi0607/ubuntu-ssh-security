FROM python:3.12-slim

# Root емес пайдаланушымен іске қосу (ең аз құқық принципі)
RUN useradd --system --no-create-home exporter
WORKDIR /app
COPY ssh_exporter.py .

ENV PORT=8000 \
    AUTH_LOG=/var/log/auth.log \
    PYTHONUNBUFFERED=1

USER exporter
EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=3s --retries=3 \
  CMD python -c "import urllib.request;urllib.request.urlopen('http://127.0.0.1:8000/health',timeout=2)"

CMD ["python", "ssh_exporter.py"]
