"""Nova: local French voice commands. Start explicitly from the application menu."""
import json
import subprocess
import datetime
import webbrowser
from urllib.parse import quote_plus

import pyaudio
from vosk import Model, KaldiRecognizer, SetLogLevel

MODEL = "/opt/infinit-nova/model"

def speak(message):
    print("Nova:", message, flush=True)
    subprocess.run(["espeak-ng", "-v", "fr", message], check=False)

def main():
    SetLogLevel(-1)
    model = Model(MODEL)
    recognizer = KaldiRecognizer(model, 16000)
    audio = pyaudio.PyAudio()
    stream = None
    try:
        stream = audio.open(format=pyaudio.paInt16, channels=1, rate=16000,
                            input=True, frames_per_buffer=4000)
        speak("Écoute active. Dites hey Nova, puis ouvre le navigateur ou quelle heure est il.")
        active = False
        while True:
            data = stream.read(4000, exception_on_overflow=False)
            if not recognizer.AcceptWaveform(data):
                continue
            phrase = json.loads(recognizer.Result()).get("text", "").lower()
            for wake in ("hey nova", "hé nova", "et nova", "hey no va", "nova"):
                if wake in phrase:
                    phrase = phrase.split(wake, 1)[1].strip()
                    active = True
                    break
            if not active:
                continue
            if not phrase:
                speak("Je vous écoute.")
                active = True
                continue
            active = False
            if "navigateur" in phrase or "ouvre internet" in phrase:
                subprocess.Popen(["chromium"])
                speak("Navigateur ouvert.")
            elif "heure" in phrase:
                speak("Il est " + datetime.datetime.now().strftime("%H heures %M"))
            elif phrase.startswith("cherche "):
                webbrowser.open("https://www.google.com/search?q=" + quote_plus(phrase[8:]))
                speak("Recherche ouverte.")
            elif "arrête" in phrase or "stop" in phrase:
                speak("À bientôt.")
                break
            else:
                speak("Commande inconnue.")
    except KeyboardInterrupt:
        pass
    finally:
        if stream is not None:
            stream.stop_stream()
            stream.close()
        audio.terminate()

if __name__ == "__main__":
    main()
