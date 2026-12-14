"""Reproduce the recording-separated engineering benchmark from released features."""
from pathlib import Path
import importlib.util
import json

import numpy as np
import pandas as pd
from sklearn.model_selection import GroupShuffleSplit
from sklearn.preprocessing import StandardScaler
from sklearn.pipeline import make_pipeline
from sklearn.ensemble import RandomForestClassifier, ExtraTreesClassifier
from sklearn.tree import DecisionTreeClassifier
from sklearn.svm import SVC
from sklearn.linear_model import LogisticRegression
from sklearn.neighbors import KNeighborsClassifier
from sklearn.metrics import (accuracy_score, balanced_accuracy_score, f1_score,
    confusion_matrix, roc_auc_score, classification_report)

ROOT = Path(__file__).resolve().parents[1]

def main():
    spec = importlib.util.spec_from_file_location(
        "trainer", ROOT / "app/ecg_console/ml_training/train_model.py")
    trainer = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(trainer)
    df = pd.read_csv(ROOT / "data/ml_training_features_dataset.csv")
    originals = df[df.origin_type == "original_hardware_recording"]
    X = originals[trainer.FEATURE_NAMES].to_numpy()
    groups = originals.source_recording.to_numpy()
    train, test = next(GroupShuffleSplit(n_splits=1, test_size=1/3,
                         random_state=42).split(X, groups=groups))
    assert not (set(groups[train]) & set(groups[test]))

    def augment(x, seed):
        trainer.RNG = np.random.default_rng(seed)
        n = 2 * len(x)
        def sample():
            return x[trainer.RNG.integers(len(x))]
        generated = [np.array([fn(sample()) for _ in range(n)])
            for fn in (trainer.perturb_normal, trainer.perturb_moderate,
                       trainer.perturb_review)]
        return np.vstack([x, *generated]), np.repeat([0, 1, 2], [len(x)+n, n, n])

    Xtr, ytr = augment(X[train], 42)
    Xte, yte = augment(X[test], 43)
    models = {
        "KNN": KNeighborsClassifier(n_neighbors=5),
        "Logistic regression": LogisticRegression(max_iter=2000, class_weight="balanced", random_state=42),
        "Extra Trees": ExtraTreesClassifier(n_estimators=300, max_depth=14, min_samples_leaf=2, class_weight="balanced", random_state=42, n_jobs=2),
        "Decision Tree": DecisionTreeClassifier(max_depth=14, min_samples_leaf=2, random_state=42, class_weight="balanced"),
        "Random Forest": RandomForestClassifier(n_estimators=300, max_depth=14, min_samples_leaf=2, class_weight="balanced", random_state=42, n_jobs=2),
        "SVM": SVC(class_weight="balanced", probability=True, random_state=42),
    }
    rows, matrices, reports = [], {}, {}
    for name, model in models.items():
        pipe = make_pipeline(StandardScaler(), model).fit(Xtr, ytr)
        pred = pipe.predict(Xte)
        prob = pipe.predict_proba(Xte)
        cm = confusion_matrix(yte, pred, labels=[0, 1, 2])
        rows.append({"model": name, "accuracy": accuracy_score(yte, pred),
            "balanced_accuracy": balanced_accuracy_score(yte, pred),
            "macro_f1": f1_score(yte, pred, average="macro"),
            "weighted_f1": f1_score(yte, pred, average="weighted"),
            "review_recall": cm[2,2] / cm[2].sum(),
            "macro_auroc": roc_auc_score(yte, prob, multi_class="ovr", average="macro")})
        matrices[name] = cm.tolist()
        reports[name] = classification_report(yte, pred, labels=[0,1,2],
            target_names=["Normal","Moderate","Requires Review"], output_dict=True,
            zero_division=0)
    out = ROOT / "benchmark_outputs"
    out.mkdir(exist_ok=True)
    pd.DataFrame(rows).to_csv(out / "metrics.csv", index=False)
    (out / "confusion_matrices.json").write_text(json.dumps(matrices, indent=2))
    (out / "class_reports.json").write_text(json.dumps(reports, indent=2))
    (out / "partition.json").write_text(json.dumps({
        "train_recording_aliases": sorted(set(groups[train])),
        "test_recording_aliases": sorted(set(groups[test])),
        "development_size": len(ytr), "test_size": len(yte)}, indent=2))
    print(pd.DataFrame(rows).to_string(index=False))
    print("Constructed feature-label benchmark; not clinical diagnostic accuracy.")

if __name__ == "__main__":
    main()
