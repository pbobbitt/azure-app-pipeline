import os
from flask import Flask, render_template

app = Flask(__name__)

# The pipeline writes the commit ID to this file when it builds the app
version_file = os.path.join(app.root_path, "version.txt")
if os.path.exists(version_file):
    with open(version_file) as f:
        VERSION = f.read().strip()
else:
    VERSION = "local"


@app.route("/")
def home():
    # Prove the environment variables worked
    search_threads = os.environ.get("SEARCH_THREADS", "Not Set")
    data_dir = os.environ.get("DATA_DIR", "/home/data")

    # Prove /home storage is accessible and writable
    os.makedirs(data_dir, exist_ok=True)
    test_file_path = os.path.join(data_dir, "test.txt")
    with open(test_file_path, "w") as f:
        f.write("Storage works!")

    return render_template("index.html", search_threads=search_threads, data_dir=data_dir)


# Open to anyone, so the pipeline can check the app without signing in
@app.route("/health")
def health():
    return VERSION, {"Content-Type": "text/plain", "Cache-Control": "no-store"}


if __name__ == "__main__":
    app.run()
