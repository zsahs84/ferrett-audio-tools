#!/usr/bin/env python3
import sys
import time
import os
import json
import urllib.request
import urllib.error

def write_status(filepath, message):
    with open(filepath, "w") as f:
        f.write(message)

def main():
    if len(sys.argv) < 5:
        sys.exit("Usage: fadr_cloud.py <api_key> <wav_path> <midi_out_path> <status_path>")

    api_key = sys.argv[1]
    wav_path = sys.argv[2]
    midi_out_path = sys.argv[3]
    status_path = sys.argv[4]

    headers = {
        "Authorization": f"Bearer {api_key}",
        "Content-Type": "application/json"
    }
    
    file_name = os.path.basename(wav_path)
    extension = "wav"
    if "." in file_name:
        extension = file_name.split(".")[-1].lower()

    try:
        # STEP 1: Request S3 Upload Ticket
        write_status(status_path, "1. Requesting S3 Upload Ticket...")
        upload_data = json.dumps({"name": file_name, "extension": extension}).encode('utf-8')
        req = urllib.request.Request("https://api.fadr.com/assets/upload2", method="POST", headers=headers, data=upload_data)
        with urllib.request.urlopen(req, timeout=60) as response:
            data = json.loads(response.read().decode())
            upload_url = data.get("url")
            s3_path = data.get("s3Path")

        # STEP 2: Pushing Audio to AWS S3
        write_status(status_path, "2. Pushing Audio to AWS S3...")
        file_size = os.path.getsize(wav_path)
        with open(wav_path, "rb") as f:
            s3_req = urllib.request.Request(upload_url, data=f, method="PUT")
            s3_req.add_header("Content-Type", f"audio/{extension}")
            s3_req.add_header("Content-Length", str(file_size))
            urllib.request.urlopen(s3_req, timeout=60)

        # STEP 3: Registering Asset in Fadr
        write_status(status_path, "3. Registering Asset...")
        asset_data = json.dumps({
            "name": file_name,
            "extension": extension,
            "group": "reaper_extraction",
            "s3Path": s3_path
        }).encode('utf-8')
        req = urllib.request.Request("https://api.fadr.com/assets", method="POST", headers=headers, data=asset_data)
        with urllib.request.urlopen(req, timeout=60) as response:
            asset = json.loads(response.read().decode()).get("asset")
            asset_id = asset.get("_id")

        # STEP 4: Trigger AI Extraction
        write_status(status_path, "4. Triggering AI Extraction...")
        task_data = json.dumps({"_id": asset_id, "stemType": "main"}).encode('utf-8')
        req = urllib.request.Request("https://api.fadr.com/assets/analyze/stem", method="POST", headers=headers, data=task_data)
        with urllib.request.urlopen(req, timeout=60) as response:
            task_id = json.loads(response.read().decode()).get("task", {}).get("_id")

        if not task_id:
            raise Exception("Failed to get task ID from Fadr.")

        # STEP 5: Poll Task Status
        while True:
            req = urllib.request.Request(f"https://api.fadr.com/tasks/{task_id}", headers={"Authorization": headers["Authorization"]})
            with urllib.request.urlopen(req, timeout=60) as response:
                raw_data = json.loads(response.read().decode())
                task_doc = raw_data.get("task", raw_data) 
                status = task_doc.get("status")
                
                if isinstance(status, dict):
                    is_complete = status.get("complete") is True
                    progress_msg = status.get("msg", "Processing...")
                    write_status(status_path, f"5. Processing... ({progress_msg})")
                    if is_complete:
                        break
                else:
                    status_str = str(status).lower()
                    write_status(status_path, f"5. Processing... (Status: {status_str})")
                    if status_str in ["complete", "completed", "success", "done", "ready"]:
                        break
                    elif status_str in ["failed", "error"]:
                        write_status(status_path, "ERROR: Task failed on Fadr's end.")
                        return
            time.sleep(3)

        # STEP 6: Identify Instrument MIDI (Strictly by Internal Tag)
        write_status(status_path, "6. Locating Bass MIDI File...")
        req = urllib.request.Request(f"https://api.fadr.com/assets/{asset_id}", headers={"Authorization": headers["Authorization"]})
        with urllib.request.urlopen(req, timeout=60) as response:
            updated_asset = json.loads(response.read().decode()).get("asset", {})
            midi_ids = updated_asset.get("midi", [])
            
        if not midi_ids:
            write_status(status_path, "ERROR: No MIDI assets were generated.")
            return

        target_midi_id = None
        
        # Look strictly for Fadr's internal midiType tag
        for mid_id in midi_ids:
            req = urllib.request.Request(f"https://api.fadr.com/assets/{mid_id}", headers={"Authorization": headers["Authorization"]})
            with urllib.request.urlopen(req, timeout=60) as response:
                midi_asset = json.loads(response.read().decode()).get("asset", {})
                midi_type = str(midi_asset.get("metaData", {}).get("midiType", "")).lower()
                
                if midi_type == "bass":
                    target_midi_id = mid_id
                    break
        
        # Fallback: If it didn't tag it 'bass', grab any stem that explicitly IS NOT a chord track
        if not target_midi_id:
            for mid_id in midi_ids:
                req = urllib.request.Request(f"https://api.fadr.com/assets/{mid_id}", headers={"Authorization": headers["Authorization"]})
                with urllib.request.urlopen(req, timeout=60) as response:
                    midi_asset = json.loads(response.read().decode()).get("asset", {})
                    asset_type = str(midi_asset.get("assetType", "")).lower()
                    
                    if "chord" not in asset_type:
                        target_midi_id = mid_id
                        break
                        
        if not target_midi_id:
            target_midi_id = midi_ids[-1]

        # STEP 7: Generate Secure Download Link
        write_status(status_path, "7. Generating Secure Download Link...")
        req = urllib.request.Request(f"https://api.fadr.com/assets/download/{target_midi_id}/download", headers={"Authorization": headers["Authorization"]})
        with urllib.request.urlopen(req, timeout=60) as response:
            download_url = json.loads(response.read().decode()).get("url")

        # STEP 8: Download the MIDI File
        write_status(status_path, "8. Downloading MIDI...")
        with urllib.request.urlopen(download_url, timeout=120) as resp, open(midi_out_path, "wb") as out_f:
            while True:
                chunk = resp.read(65536)
                if not chunk:
                    break
                out_f.write(chunk)

        # FINISH
        write_status(status_path, "DONE")

    except urllib.error.HTTPError as e:
        error_body = e.read().decode()
        write_status(status_path, f"ERROR: HTTP {e.code} - {error_body}")
    except Exception as e:
        write_status(status_path, f"ERROR: {str(e)}")

if __name__ == "__main__":
    main()
