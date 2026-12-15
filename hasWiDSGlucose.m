function available = hasWiDSGlucose(X)
fields = ["d1_glucose_min","d1_glucose_max","h1_glucose_min","h1_glucose_max","glucose_apache"];
available = any(isfinite(X{:,fields}),2);
end
