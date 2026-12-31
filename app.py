import os
from flask import Flask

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

    return f"""
    <h1>Azure App Pipeline</h1>
    <p><b>SEARCH_THREADS:</b> {search_threads}</p>
    <p><b>Storage Path:</b> {data_dir} (Verified Writable!)</p>
    """


if __name__ == "__main__":
    app.run()
