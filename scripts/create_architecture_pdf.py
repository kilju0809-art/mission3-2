#!/usr/bin/env python3
"""Create a small, dependency-free architecture diagram PDF for mission3-2."""
from pathlib import Path


OUT = Path(__file__).resolve().parents[1] / "docs" / "architecture.pdf"
WIDTH, HEIGHT = 900, 600
ops: list[str] = []


def text(x: int, y: int, value: str, size: int = 12, bold: bool = False) -> None:
    escaped = value.replace("\\", "\\\\").replace("(", "\\(").replace(")", "\\)")
    font = "F2" if bold else "F1"
    ops.append(f"BT /{font} {size} Tf {x} {y} Td ({escaped}) Tj ET")


def rect(x: int, y: int, w: int, h: int, fill: bool = False) -> None:
    ops.append(f"{x} {y} {w} {h} re {'B' if fill else 'S'}")


def line(x1: int, y1: int, x2: int, y2: int) -> None:
    ops.append(f"{x1} {y1} m {x2} {y2} l S")


def arrow(x1: int, y1: int, x2: int, y2: int) -> None:
    line(x1, y1, x2, y2)
    ops.append(f"{x2} {y2} m {x2-8} {y2+5} l {x2-8} {y2-5} l h f")


ops.extend(["0.08 0.24 0.15 RG", "0.08 0.24 0.15 rg", "1.5 w"])
text(40, 555, "MISSION3-2 | PUBLIC WEB SERVICE ARCHITECTURE", 19, True)
text(40, 530, "External HTTP request path and scoped network access", 11)

# VPC and public subnet boundaries.
ops.append("0.16 0.35 0.22 RG 1.8 w")
rect(290, 100, 560, 390)
text(310, 465, "VPC 10.32.0.0/16", 15, True)
ops.append("0.43 0.55 0.34 RG 1.3 w [5 3] 0 d")
rect(330, 135, 480, 285)
ops.append("[] 0 d")
text(350, 395, "PUBLIC SUBNET 10.32.1.0/24", 13, True)

# Internet Gateway outside the VPC boundary; arrows show inbound/outbound path.
ops.append("0.72 0.48 0.18 RG 0.94 0.76 0.36 rg 1.5 w")
rect(60, 330, 160, 72, True)
text(77, 371, "INTERNET", 15, True)
text(78, 349, "external client", 11)
ops.append("0.08 0.24 0.15 RG 0.08 0.24 0.15 rg 1.5 w")
rect(240, 330, 115, 72)
text(251, 372, "Internet", 12, True)
text(251, 352, "Gateway", 12, True)

# Route table and server access boundary.
ops.append("0.80 0.89 0.78 rg 0.08 0.24 0.15 RG")
rect(365, 245, 125, 77, True)
text(377, 292, "ROUTE TABLE", 11, True)
text(377, 273, "0.0.0.0/0", 10)
text(377, 256, "to IGW", 10)

ops.append("0.96 0.92 0.76 rg 0.08 0.24 0.15 RG")
rect(520, 245, 130, 77, True)
text(532, 293, "SECURITY GROUP", 10, True)
text(532, 273, "HTTP 80: public", 9)
text(532, 256, "SSH 22: /32 only", 9)

ops.append("0.86 0.91 0.84 rg 0.08 0.24 0.15 RG")
rect(680, 235, 105, 98, True)
text(697, 300, "EC2", 15, True)
text(690, 280, "Amazon Linux", 9)
text(693, 263, "Nginx", 11, True)
text(689, 247, "/health = OK", 9)

ops.append("0.08 0.24 0.15 RG 1.8 w")
arrow(220, 366, 240, 366)
arrow(355, 366, 520, 300)
arrow(650, 284, 680, 284)
arrow(650, 269, 670, 269)

text(371, 215, "Default route: 0.0.0.0/0 -> Internet Gateway", 10)
text(341, 183, "Inbound: TCP 80 from 0.0.0.0/0; TCP 22 from CloudShell egress IP/32", 10)
text(341, 163, "Outbound: EC2 uses the public subnet route through the Internet Gateway", 10)
text(40, 72, "Verification: GET http://<public-ip>/health -> HTTP 200, body OK", 11, True)
text(40, 52, "No Elastic IP, NAT Gateway, Load Balancer, or RDS is required for this lab.", 10)

stream = ("\n".join(ops) + "\n").encode("ascii")
objects = [
    b"<< /Type /Catalog /Pages 2 0 R >>",
    b"<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
    f"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 {WIDTH} {HEIGHT}] /Resources << /Font << /F1 4 0 R /F2 5 0 R >> >> /Contents 6 0 R >>".encode("ascii"),
    b"<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>",
    b"<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >>",
    b"<< /Length " + str(len(stream)).encode("ascii") + b" >>\nstream\n" + stream + b"endstream",
]
pdf = bytearray(b"%PDF-1.4\n% mission3-2 architecture\n")
offsets = [0]
for i, obj in enumerate(objects, start=1):
    offsets.append(len(pdf))
    pdf.extend(f"{i} 0 obj\n".encode("ascii"))
    pdf.extend(obj)
    pdf.extend(b"\nendobj\n")
xref = len(pdf)
pdf.extend(f"xref\n0 {len(objects)+1}\n0000000000 65535 f \n".encode("ascii"))
for offset in offsets[1:]:
    pdf.extend(f"{offset:010d} 00000 n \n".encode("ascii"))
pdf.extend(f"trailer\n<< /Size {len(objects)+1} /Root 1 0 R >>\nstartxref\n{xref}\n%%EOF\n".encode("ascii"))
OUT.parent.mkdir(parents=True, exist_ok=True)
OUT.write_bytes(pdf)
print(f"Created {OUT}")
