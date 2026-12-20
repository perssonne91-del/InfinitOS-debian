"""Game Zone — launcher for installed game clients."""
import shutil
import subprocess
import tkinter as tk
from tkinter import ttk, messagebox

clients = [
    ("Steam", "steam"),
    ("Lutris", "lutris"),
    ("Wine", "winecfg"),
]

def main():
    root = tk.Tk()
    root.title("Game Zone")
    root.geometry("480x320")
    frame = ttk.Frame(root, padding=24)
    frame.pack(fill="both", expand=True)
    ttk.Label(frame, text="Game Zone", font=("Sans", 22, "bold")).pack(anchor="w")
    ttk.Label(frame, text="Vos lanceurs et outils de jeux").pack(anchor="w", pady=(0, 18))
    for label, command in clients:
        row = ttk.Frame(frame)
        row.pack(fill="x", pady=6)
        ttk.Label(row, text=label).pack(side="left")
        executable = shutil.which(command)
        def launch(path=executable):
            try:
                subprocess.Popen([path])
            except OSError as exc:
                messagebox.showerror("Game Zone", str(exc))
        ttk.Button(row, text="Ouvrir" if executable else "Non installé",
                   command=launch, state="normal" if executable else "disabled").pack(side="right")
    root.mainloop()

if __name__ == "__main__":
    main()
