# app.py
import gradio as gr
import subprocess
import os
import time
import shlex

# --- Configuration ---
# IMPORTANT: Update this path to the absolute path of your cloned Wan2.2 repository on the instance
WAN_REPO_PATH = "/root/Wan2.2" 
T2V_MODEL_PATH = os.path.join(WAN_REPO_PATH, "Wan2.2-T2V-A14B")
# Note: The Wan-Animate model (e.g., Wan-AI/Wan2.2-Animate-14B) must be downloaded separately for the Animate tab to be functional.

# --- Backend Logic ---
def generate_t2v_wan22(prompt):
    """
    Calls the generate.py script for the Wan 2.2 A14B model at 720p resolution.
    """
    print(f"Starting Wan 2.2 A14B T2V generation for prompt: {prompt}")
    
    command = [
        "python", "generate.py",
        "--task", "t2v-a14B",
        "--size", "1280*720",
        "--ckpt_dir", T2V_MODEL_PATH,
        "--prompt", prompt
    ]

    try:
        # Execute the command from within the model's directory
        process = subprocess.run(
            command, 
            check=True, 
            cwd=WAN_REPO_PATH, 
            capture_output=True, 
            text=True
        )
        print(process.stdout)

        # Find the latest generated mp4 file in the output directory
        # This logic assumes the script saves to a predictable directory based on the prompt.
        # This may need adjustment based on the script's actual behavior.
        output_dir_name = "t2v-a14B_1280*720_1_1_" + prompt.replace(" ", "_")
        output_dir = os.path.join(WAN_REPO_PATH, output_dir_name)
        
        if not os.path.isdir(output_dir):
             raise gr.Error(f"Output directory not found: {output_dir}")

        generated_files = [f for f in os.listdir(output_dir) if f.endswith('.mp4')]
        if not generated_files:
             raise gr.Error("Generation script ran, but no MP4 file was found.")
        
        latest_file = max(generated_files, key=lambda f: os.path.getmtime(os.path.join(output_dir, f)))
        output_filepath = os.path.join(output_dir, latest_file)
        
        print(f"Video generated: {output_filepath}")
        return output_filepath

    except subprocess.CalledProcessError as e:
        print(f"Error during video generation: {e.stderr}")
        raise gr.Error(f"Script execution failed. Error: {e.stderr}")
    except Exception as e:
        print(f"An unexpected error occurred: {e}")
        raise gr.Error(f"An unexpected error occurred: {e}")

def animate_character_placeholder(character_image, motion_video):
    raise gr.Error("Wan-Animate not implemented. Download the Animate model and create the backend function.")

# --- UI Definition ---
with gr.Blocks(theme=gr.themes.Soft(), title="Wan 2.2 A14B Web UI") as demo:
    gr.Markdown("# Wan 2.2 (A14B) High-Performance Interface")
    gr.Markdown("### State-of-the-art text-to-video generation with cinematic quality")
    
    with gr.Tabs():
        with gr.TabItem("Text-to-Video (720p)"):
            gr.Markdown("Generate high-quality 720p videos from text prompts using the Wan 2.2 A14B model.")
            
            t2v_prompt = gr.Textbox(
                label="Prompt", 
                placeholder="A cinematic, photorealistic shot of a majestic eagle soaring over snow-capped mountains at sunrise...", 
                lines=3,
                info="Describe the video you want to generate. Be specific about camera angles, lighting, and motion."
            )
            
            with gr.Row():
                t2v_button = gr.Button("Generate Video", variant="primary", size="lg")
                t2v_clear = gr.Button("Clear", variant="secondary")
            
            t2v_output = gr.Video(label="Generated Video", height=400)
            
            gr.Markdown("#### Tips for better results:")
            gr.Markdown("""
            - Use cinematic terminology (e.g., "close-up shot", "wide angle", "tracking shot")
            - Specify lighting conditions (e.g., "golden hour", "dramatic shadows", "soft lighting")
            - Include motion descriptions (e.g., "slowly panning", "dynamic movement", "smooth transition")
            - Be specific about style and aesthetics
            """)

        with gr.TabItem("Wan-Animate"):
            gr.Markdown("### Unified model for character animation and replacement")
            gr.Markdown("*Note: This feature requires additional model downloads and configuration.*")
            
            with gr.Row():
                character_image = gr.Image(type="filepath", label="Character Image")
                motion_video = gr.Video(label="Input Motion Video")
            
            animate_button = gr.Button("Animate Character", variant="primary")
            animate_output = gr.Video(label="Animated Video")
            
            gr.Markdown("Upload a character image and a motion video to animate the character with the given motion.")

        with gr.TabItem("Settings & Info"):
            gr.Markdown("### Model Information")
            gr.Markdown(f"""
            - **Model**: Wan 2.2 T2V-A14B
            - **Architecture**: Mixture of Experts (MoE)
            - **Output Resolution**: 1280x720 (720p)
            - **Model Path**: `{T2V_MODEL_PATH}`
            - **Repository Path**: `{WAN_REPO_PATH}`
            """)
            
            gr.Markdown("### System Status")
            system_info = gr.Markdown("Click 'Check System' to view current status")
            check_system_btn = gr.Button("Check System Status")
            
            def check_system():
                try:
                    gpu_info = subprocess.run(['nvidia-smi', '--query-gpu=memory.used,memory.total', '--format=csv,noheader,nounits'], 
                                            capture_output=True, text=True, check=True)
                    return f"GPU Memory: {gpu_info.stdout.strip()}"
                except:
                    return "GPU information unavailable"
            
            check_system_btn.click(fn=check_system, outputs=system_info)

    # --- Event Handlers ---
    t2v_button.click(fn=generate_t2v_wan22, inputs=t2v_prompt, outputs=t2v_output)
    t2v_clear.click(fn=lambda: "", outputs=t2v_prompt)
    animate_button.click(fn=animate_character_placeholder, inputs=[character_image, motion_video], outputs=animate_output)

# --- Launch ---
if __name__ == "__main__":
    demo.queue(max_size=10, default_concurrency_limit=2)
    demo.launch(
        server_name="0.0.0.0", 
        server_port=7860,
        show_error=True,
        show_tips=True,
        enable_queue=True
    )