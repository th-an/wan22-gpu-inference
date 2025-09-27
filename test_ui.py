#!/usr/bin/env python3
# test_ui.py - Simple test to validate Gradio UI
import gradio as gr
import sys

def test_function(prompt):
    return f"✅ UI Test Successful!\nInput received: {prompt}"

print("🧪 Testing Gradio Interface...")
print(f"🐍 Python version: {sys.version}")
print(f"🚀 Gradio version: {gr.__version__}")

# Create simple interface
demo = gr.Interface(
    fn=test_function,
    inputs=gr.Textbox(label="Test Input", placeholder="Enter test text here..."),
    outputs=gr.Textbox(label="Test Output"),
    title="🧪 Wan 2.2 UI Test",
    description="Simple test to validate Gradio interface functionality"
)

if __name__ == "__main__":
    print("✅ Gradio interface created successfully!")
    print("🌐 Starting server (will run for 5 seconds)...")
    try:
        # Launch without browser for testing
        demo.launch(server_name="127.0.0.1", server_port=7860, share=False, quiet=True)
    except KeyboardInterrupt:
        print("👋 Interface test completed!")