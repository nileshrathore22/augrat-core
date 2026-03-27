package com.augrat.model;

import java.util.ArrayList;
import java.util.List;
import lombok.Data;

@Data
public class JsonBugBlockModels {
    private String nameOfBug;
    private String className;
    private String methodName;
    private int numberOfLines;
    private List<String> headers = new ArrayList<>();
    private String bugInfo;
    private List<String> bugBlock = new ArrayList<>();
}
