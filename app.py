import os
from flask import Flask, render_template

app = Flask(__name__)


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


if __name__ == "__main__":
    app.run()
