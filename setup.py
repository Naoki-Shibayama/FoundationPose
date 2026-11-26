"""Package the mesh-based FoundationPose estimator and its mycpp extension."""

import subprocess
import sys
from pathlib import Path

from setuptools import Extension, find_namespace_packages, setup
from setuptools.command.build_ext import build_ext


class CMakeBuildExt(build_ext):
    def build_extension(self, ext):
        import pybind11

        source = Path(__file__).resolve().parent / "mycpp"
        build = Path(self.build_temp).resolve() / ext.name
        output = Path(self.get_ext_fullpath(ext.name)).resolve()
        build.mkdir(parents=True, exist_ok=True)
        output.parent.mkdir(parents=True, exist_ok=True)

        subprocess.run(
            [
                "cmake",
                "-S",
                str(source),
                "-B",
                str(build),
                "-DCMAKE_BUILD_TYPE=Release",
                f"-DCMAKE_LIBRARY_OUTPUT_DIRECTORY={output.parent}",
                "-DPYBIND11_FINDPYTHON=ON",
                f"-DPython_EXECUTABLE={sys.executable}",
                f"-Dpybind11_DIR={pybind11.get_cmake_dir()}",
            ],
            check=True,
        )
        subprocess.run(["cmake", "--build", str(build), "--config", "Release"], check=True)
        if not output.is_file():
            raise RuntimeError(f"CMake did not produce the expected extension at {output}")


setup(
    name="foundationpose",
    version="0.1.0",
    python_requires=">=3.10",
    py_modules=["estimater", "Utils", "datareader"],
    packages=find_namespace_packages(include=["learning", "learning.*"]),
    ext_modules=[Extension("mycpp", sources=[])],
    cmdclass={"build_ext": CMakeBuildExt},
    install_requires=[
        "torch",
        "torchvision",
        "pytorch3d",
        "nvdiffrast",
        "numpy>=2",
        "scipy",
        "h5py",
        "joblib",
        "PyYAML>=6",
        "ruamel.yaml>=0.18",
        "opencv-python-headless",
        "imageio",
        "open3d",
        "trimesh",
        "transformations",
        "matplotlib",
        "pandas",
        "Pillow",
        "kornia>=0.7",
        "omegaconf>=2.3",
        "psutil",
        "tqdm",
        "warp-lang",
    ],
)
