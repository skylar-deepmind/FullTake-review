"""Convert the pinned MIT-licensed DeepLabV3+ checkpoint into FullTake's food model."""

import argparse
import hashlib
from pathlib import Path

import coremltools as ct
import numpy as np
import segmentation_models_pytorch as smp
import torch
from coremltools.optimize.coreml import (
    OpLinearQuantizerConfig,
    OptimizationConfig,
    linear_quantize_weights,
)


CHECKPOINT_SHA256 = "6ecc4da2210d8a2128f6a79670d40f25c8f5ffbf11b3358689669c431896600f"


class FoodProbability(torch.nn.Module):
    def __init__(self, checkpoint: Path):
        super().__init__()
        self.net = smp.DeepLabV3Plus(
            encoder_name="mobilenet_v2", encoder_weights=None, in_channels=3, classes=104
        )
        self.net.load_state_dict(torch.load(checkpoint, map_location="cpu", weights_only=True))

    def forward(self, image):
        features = self.net.encoder(image)
        logits = self.net.segmentation_head[0](self.net.decoder(features))
        food = torch.logsumexp(logits[:, 1:], dim=1, keepdim=True)
        return (food - logits[:, :1]).sigmoid()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("checkpoint", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    with args.checkpoint.open("rb") as file:
        digest = hashlib.file_digest(file, "sha256").hexdigest()
    if digest != CHECKPOINT_SHA256:
        parser.error("The checkpoint SHA-256 does not match FoodCoverage-Notice.txt.")

    torch.set_num_threads(3)
    model = FoodProbability(args.checkpoint).eval()
    example = torch.zeros((1, 3, 384, 384))
    with torch.inference_mode():
        traced = torch.jit.trace(model, example)
    mlprogram = ct.convert(
        traced,
        inputs=[ct.TensorType(name="photo", shape=example.shape, dtype=np.float32)],
        outputs=[ct.TensorType(name="food", dtype=np.float16)],
        convert_to="mlprogram",
        minimum_deployment_target=ct.target.iOS17,
    )
    mlprogram.short_description = (
        "Food probability map derived from the MIT-licensed MobileNetV2 DeepLabV3+ FoodSeg103 weights."
    )
    mlprogram.author = "mawiie"
    mlprogram.license = "MIT"
    config = OptimizationConfig(
        global_config=OpLinearQuantizerConfig(
            mode="linear_symmetric", dtype="int8", granularity="per_channel", weight_threshold=512
        )
    )
    linear_quantize_weights(mlprogram, config=config).save(str(args.output))


if __name__ == "__main__":
    main()
