import os
import random
import time
import subprocess
import logging

logging.basicConfig(filename='C:\\mde_simulator.log', level=logging.INFO,
                    format='%(asctime)s - %(message)s')

def simulate_eicar_download():
    logging.info("Triggering: EICAR Download Test")
    ps_command = (
        "Write-Output 'X5O!P%@AP[4\\PZX54(P^)7CC)7}$EICAR-STANDARD-ANTIVIRUS-TEST-FILE!$H+H*' "
        "| Out-File -FilePath C:\\Temp\\eicar.txt -Encoding ascii"
    )
    subprocess.run(["powershell", "-Command", ps_command], capture_output=True)

def simulate_registry_persistence():
    logging.info("Triggering: Registry Persistence Test")
    ps_command = (
        "New-ItemProperty -Path 'HKCU:\\Software\\Microsoft\\Windows\\CurrentVersion\\Run' "
        "-Name 'FakeUpdater' -Value 'C:\\Windows\\System32\\cmd.exe /c echo update' -Force"
    )
    subprocess.run(["powershell", "-Command", ps_command], capture_output=True)

incidents = [simulate_eicar_download, simulate_registry_persistence]

def run_lab():
    logging.info("MS Defender Evaluation Lab Simulator Started.")
    if not os.path.exists("C:\\Temp"):
        os.makedirs("C:\\Temp")

    while True:
        sleep_time = random.randint(3600, 14400)
        logging.info(f"Sleeping for {sleep_time / 3600:.2f} hours before next incident...")
        time.sleep(sleep_time)
        attack = random.choice(incidents)
        try:
            attack()
        except Exception as e:
            logging.error(f"Error running {attack.__name__}: {e}")

if __name__ == "__main__":
    run_lab()