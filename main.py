import os
import base64
import mimetypes
from html.parser import HTMLParser
from typing import List, Dict


class ImageHTMLParser(HTMLParser):
    def __init__(self):
        super().__init__()
        self.images = []

    def handle_starttag(self, tag, attrs):
        if tag.lower() == "img":
            for attr, value in attrs:
                if attr == "src":
                    self.images.append(value)


class HTMLImageProcessor:
    def __init__(self):
        self.result = {
            "success": {},
            "fail": {}
        }

    def get_html_files(self, paths: List[str]) -> List[str]:
        html_files = []

        for path in paths:
            if os.path.isfile(path) and path.endswith(".html"):
                html_files.append(path)

            elif os.path.isdir(path):
                for root, _, files in os.walk(path):
                    for file in files:
                        if file.endswith(".html"):
                            html_files.append(os.path.join(root, file))

        return html_files

    def image_to_base64(self, image_path: str) -> str:
        with open(image_path, "rb") as img:
            encoded = base64.b64encode(img.read()).decode("utf-8")

        mime_type, _ = mimetypes.guess_type(image_path)
        return f"data:{mime_type};base64,{encoded}"

    def process_html(self, html_path: str):
        try:
            with open(html_path, "r", encoding="utf-8") as file:
                content = file.read()

            parser = ImageHTMLParser()
            parser.feed(content)

            for img_src in parser.images:
                image_path = os.path.join(os.path.dirname(html_path), img_src)

                try:
                    base64_img = self.image_to_base64(image_path)
                    content = content.replace(img_src, base64_img)

                    self.result["success"][image_path] = "OK"

                except Exception as e:
                    self.result["fail"][image_path] = str(e)

            new_file = html_path.replace(".html", "_base64.html")
            with open(new_file, "w", encoding="utf-8") as file:
                file.write(content)

        except Exception as e:
            self.result["fail"][html_path] = str(e)

    def run(self, paths: List[str]) -> Dict:
        html_files = self.get_html_files(paths)

        for html in html_files:
            self.process_html(html)

        return self.result


# ---------------- USO ----------------

if __name__ == "__main__":
    paths = [
    "test/"
]

    processor = HTMLImageProcessor()
    result = processor.run(paths)

    print(result)
