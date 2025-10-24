# app.py
from flask import Flask, jsonify
import os

app = Flask(__name__)

@app.route('/')
def index():
    return jsonify(message="Hello from Flask on Render or local!"), 200

if __name__ == "__main__":
    # When running locally: use PORT env var if present, otherwise 5000
    port = int(os.environ.get("PORT", 5000))
    # Listen on 0.0.0.0 so Render (and Docker) can reach it
    app.run(host="0.0.0.0", port=port)
