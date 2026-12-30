# ComfyUI custom node: some torch.linalg kernels are missing for the T4 in this torch build, so fall back to the CPU.
import torch
def _wrap(f):
    def g(*a, **k):
        try:
            return f(*a, **k)
        except RuntimeError as e:
            if "no kernel image" not in str(e): raise
            dev = a[0].device
            r = f(*[x.cpu() if torch.is_tensor(x) else x for x in a], **k)
            if torch.is_tensor(r): return r.to(dev)
            return type(r)(*[x.to(dev) for x in r]) if hasattr(r, "_fields") else tuple(x.to(dev) for x in r)
    return g
for n in ("solve", "solve_ex", "lstsq", "cholesky", "cholesky_ex", "eigh", "eigvalsh", "svd", "qr", "inv"):
    setattr(torch.linalg, n, _wrap(getattr(torch.linalg, n)))
NODE_CLASS_MAPPINGS = {}
