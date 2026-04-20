import time
import random
import logging
import os

from incident_eicar import EicarDownload
from incident_registry import RegistryPersistence
from incident_ransomware import RansomwareShadowCopy

# Setup global logging
logging.basicConfig(
    filename='C:\\mde_simulator.log',
    level=logging.INFO,
    format='%(asctime)s - [%(levelname)s] - %(message)s'
)

# Configuration map: Generator instance => Number of generated incidents per hour
ATTACK_PROFILE = {
    EicarDownload(): 5.0,
    RegistryPersistence(): 5.0,
    RansomwareShadowCopy(): 5.0
}

TICK_INTERVAL_SECONDS = 60

def generate_incident(incident):
    """Helper function to execute incident generator."""
    logging.info(f"Running incident generator '{incident.name}'.")
    try:
        success = incident.generate()
        if success:
            logging.info(f"Incident generator '{incident.name}' completed successfully.")
        else:
            logging.warning(f"Incident generator '{incident.name}' threw a sub-process error.")
    except Exception as e:
        logging.error(f"'{incident.name}' incident generator caused a fatal Python error: {e}")


def run_orchestrator():
    logging.info("=========================================")
    logging.info("MDE Threat Orchestrator Service Started")
    logging.info("=========================================")

    if not os.path.exists("C:\\Temp"):
        os.makedirs("C:\\Temp")

    # =================================================================
    # IMMEDIATE RUN: Run all incident generators once on startup
    # =================================================================
    logging.info("Executing all incident generators at startup (to deterministically generate all incidents fast)...")

    for incident in ATTACK_PROFILE.keys():
        generate_incident(incident)

    # =================================================================
    # CONTINUOUS LOOP: Probabilistic incident generation
    # =================================================================
    logging.info(f"Entering continuous loop. Tick interval: {TICK_INTERVAL_SECONDS}s")

    while True:
        time.sleep(TICK_INTERVAL_SECONDS)

        for incident, incidents_per_hour in ATTACK_PROFILE.items():
            probability_per_tick = incidents_per_hour * (TICK_INTERVAL_SECONDS / 3600.0)

            if random.random() < probability_per_tick:
                generate_incident(incident)


if __name__ == "__main__":
    run_orchestrator()