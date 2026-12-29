import csv
import json
import math
import sys
from pathlib import Path

import torch
import torch.nn.functional as F

project = Path(__file__).resolve().parent
sys.path.insert(0, str(project))
from collocation_points import collocation_physics_loss
from pinn_model import PINN

output = Path(__file__).resolve().parent / 'pinn_history_rerun'
output.mkdir(exist_ok=True)
torch.set_num_threads(1)
torch.manual_seed(42)


def load(split):
    with (project / 'data' / f'pinn_{split}_data.csv').open(
        newline='', encoding='utf-8'
    ) as file:
        rows = list(csv.DictReader(file))
    x = torch.tensor([[float(r[k]) for k in ('x_norm', 'y_norm', 't_norm')]
                      for r in rows], dtype=torch.float32)
    y = torch.tensor([[float(r['temperature'])] for r in rows], dtype=torch.float32)
    return x, y


def metrics(model, x, y):
    with torch.no_grad():
        pred = model(x)
        error = pred - y
        mse = error.square().mean().item()
        return {'mse': mse, 'rmse': math.sqrt(mse),
                'mae': error.abs().mean().item(),
                'relative_l2': (error.norm() / y.norm()).item(),
                'prediction_min': pred.min().item(),
                'prediction_max': pred.max().item()}


train_x, train_y = load('training')
val_x, val_y = load('validation')
test_x, test_y = load('test')
model = PINN()
optimizer = torch.optim.Adam(model.parameters(), lr=0.001)
best_loss, best_state, best_epoch = float('inf'), None, None
history = []

for epoch in range(1, 301):
    model.train()
    optimizer.zero_grad()
    data_loss = F.mse_loss(model(train_x), train_y)
    physics_loss = collocation_physics_loss(model, thermal_diffusivity=0.01, num_points=128)
    loss = data_loss + physics_loss
    loss.backward()
    optimizer.step()
    model.eval()
    with torch.no_grad():
        val_loss = F.mse_loss(model(val_x), val_y).item()
    history.append({'epoch': epoch, 'train_total_loss': loss.item(),
                    'train_data_mse': data_loss.item(),
                    'train_physics_mse': physics_loss.item(), 'validation_mse': val_loss})
    if val_loss < best_loss:
        best_loss, best_epoch = val_loss, epoch
        best_state = {k: v.detach().clone() for k, v in model.state_dict().items()}
    if epoch % 50 == 0:
        print(f'Epoch {epoch}/300 validation MSE={val_loss:.6f}', flush=True)

model.load_state_dict(best_state)
model.eval()
torch.save(model.state_dict(), output / 'pinn_rerun.pth')
with (output / 'training_history.csv').open('w', newline='', encoding='utf-8') as file:
    writer = csv.DictWriter(file, fieldnames=history[0].keys())
    writer.writeheader()
    writer.writerows(history)

summary = {'run': 'new reproducibility run, seed 42', 'epochs': 300,
           'network': [3, 32, 32, 1], 'activation': 'tanh',
           'optimizer': 'Adam', 'learning_rate': 0.001,
           'collocation_points_per_epoch': 128, 'alpha': 0.01,
           'alpha_note': 'Provisional normalized-coordinate software value',
           'temperature_unit': 'Unconfirmed', 'best_epoch': best_epoch,
           'last_train_total_loss': history[-1]['train_total_loss'],
           'best_validation': metrics(model, val_x, val_y),
           'test': metrics(model, test_x, test_y)}
with (output / 'metrics.json').open('w', encoding='utf-8') as file:
    json.dump(summary, file, indent=2)
print(json.dumps(summary, indent=2))
