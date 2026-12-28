package org.dartprogress.ocrlab;

import android.app.Activity;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Rect;
import android.os.Bundle;
import android.util.Log;
import android.widget.TextView;

import com.google.android.gms.tasks.Tasks;
import com.google.mlkit.vision.common.InputImage;
import com.google.mlkit.vision.text.Text;
import com.google.mlkit.vision.text.TextRecognition;
import com.google.mlkit.vision.text.TextRecognizer;
import com.google.mlkit.vision.text.latin.TextRecognizerOptions;

import org.json.JSONArray;
import org.json.JSONObject;

import java.io.BufferedReader;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.io.OutputStream;
import java.nio.charset.StandardCharsets;
import java.util.concurrent.TimeUnit;

public final class BenchmarkActivity extends Activity {
    private static final String TAG = "Hb10MlKit";

    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        TextView status = new TextView(this);
        status.setText("HB10 OCR benchmark running");
        setContentView(status);
        new Thread(() -> runBenchmark(status)).start();
    }

    private void runBenchmark(TextView status) {
        try (TextRecognizer recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)) {
            JSONArray manifest;
            try (InputStream input = getAssets().open("manifest.json")) {
                BufferedReader reader = new BufferedReader(new InputStreamReader(input, StandardCharsets.UTF_8));
                StringBuilder json = new StringBuilder();
                String line;
                while ((line = reader.readLine()) != null) {
                    json.append(line);
                }
                manifest = new JSONArray(json.toString());
            }
            JSONObject lines = new JSONObject();
            JSONObject elements = new JSONObject();
            long started = System.nanoTime();
            for (int i = 0; i < manifest.length(); i++) {
                JSONObject item = manifest.getJSONObject(i);
                String id = item.getString("id");
                Bitmap bitmap;
                try (InputStream input = getAssets().open(item.getString("file"))) {
                    bitmap = BitmapFactory.decodeStream(input);
                }
                if (bitmap == null) {
                    throw new IllegalStateException("Bitmap decode failed: " + id);
                }
                Text result;
                try {
                    result = Tasks.await(recognizer.process(InputImage.fromBitmap(bitmap, 0)), 30, TimeUnit.SECONDS);
                } finally {
                    bitmap.recycle();
                }
                JSONArray lineWords = new JSONArray();
                JSONArray elementWords = new JSONArray();
                for (Text.TextBlock block : result.getTextBlocks()) {
                    for (Text.Line line : block.getLines()) {
                        lineWords.put(word(line.getText(), line.getBoundingBox(), line.getConfidence()));
                        for (Text.Element element : line.getElements()) {
                            elementWords.put(word(element.getText(), element.getBoundingBox(), element.getConfidence()));
                        }
                    }
                }
                lines.put(id, lineWords);
                elements.put(id, elementWords);
                Log.i(TAG, id + ": " + lineWords.length() + " lines; " + elementWords.length() + " elements");
            }
            JSONObject output = new JSONObject();
            output.put("lines", lines);
            output.put("elements", elements);
            output.put("count", manifest.length());
            output.put("elapsedMs", (System.nanoTime() - started) / 1_000_000);
            try (OutputStream file = openFileOutput("mlkit-raw.json", MODE_PRIVATE)) {
                file.write(output.toString(2).getBytes(StandardCharsets.UTF_8));
            }
            Log.i(TAG, "BENCHMARK_COMPLETE " + manifest.length());
            runOnUiThread(() -> status.setText("Benchmark complete"));
        } catch (Exception exception) {
            Log.e(TAG, "BENCHMARK_FAILED", exception);
            runOnUiThread(() -> status.setText("Benchmark failed: " + exception));
        }
    }

    private JSONObject word(String text, Rect box, float confidence) throws Exception {
        if (box == null) {
            throw new IllegalStateException("Recognized text without a bounding box: " + text);
        }
        JSONObject word = new JSONObject();
        word.put("text", text);
        word.put("box", new JSONArray().put(box.left).put(box.top).put(box.right).put(box.bottom));
        word.put("confidence", confidence);
        return word;
    }
}
