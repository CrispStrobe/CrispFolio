FROM python:3.12-slim

# CPU-only Tesseract 5 with classical & scholarly script packs (zero GPU needed).
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
       tesseract-ocr \
       tesseract-ocr-lat \
       tesseract-ocr-grc \
       tesseract-ocr-deu \
       tesseract-ocr-deu-frak \
       tesseract-ocr-frk \
       tesseract-ocr-eng \
       tesseract-ocr-fra \
       tesseract-ocr-heb \
       tesseract-ocr-ara \
       tesseract-ocr-syr \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --system --uid 10001 --no-create-home crispfolio \
    && mkdir -p /app /data \
    && chown crispfolio:crispfolio /data

WORKDIR /app
COPY app.py /app/app.py

USER crispfolio
EXPOSE 8080
ENV CRISPFOLIO_DATA_DIR=/data
ENV CRISPFOLIO_BIND=0.0.0.0
ENV CRISPFOLIO_PORT=8080

CMD ["python3", "/app/app.py"]
