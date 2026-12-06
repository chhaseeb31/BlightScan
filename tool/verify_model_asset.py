"""Offline, dependency-free inspection of the bundled TFLite FlatBuffer.

This checks the file identity and serialized tensor descriptors, not execution.
Run from any directory: python tool/verify_model_asset.py
"""
import hashlib
import json
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MODELS = ROOT / 'assets/models'
EXPECTED_SHA = 'c2363ded7782920b0af5793cde1b53d4fbea8189e43eac6cf72ea8a69b9e02a2'
EXPECTED_LABELS = ['Healthy', 'Late Blight', 'Other Tomato Conditions']


def inspect_model(data):
    def u32(offset):
        return struct.unpack_from('<I', data, offset)[0]

    def i32(offset):
        return struct.unpack_from('<i', data, offset)[0]

    def u16(offset):
        return struct.unpack_from('<H', data, offset)[0]

    def field(table, slot):
        vtable = table - i32(table)
        entry = 4 + 2 * slot
        if entry >= u16(vtable):
            return None
        relative = u16(vtable + entry)
        return table + relative if relative else None

    def vector(table, slot):
        location = field(table, slot)
        if location is None:
            return []
        base = location + u32(location)
        return [base + 4 + 4 * i for i in range(u32(base))]

    def table_vector(table, slot):
        return [address + u32(address) for address in vector(table, slot)]

    def int_vector(table, slot):
        return [i32(address) for address in vector(table, slot)]

    def describe_tensor(tensor):
        dtype = field(tensor, 1)
        type_code = data[dtype] if dtype is not None else 0
        return {'shape': int_vector(tensor, 0),
                'type': 'float32' if type_code == 0 else f'enum:{type_code}'}

    assert data[4:8] == b'TFL3', 'Invalid TFLite identifier'
    root = u32(0)
    graphs = table_vector(root, 2)
    assert len(graphs) == 1, 'Expected one model subgraph'
    graph = graphs[0]
    tensors = table_vector(graph, 0)
    return {
        'input': [describe_tensor(tensors[i]) for i in int_vector(graph, 1)],
        'output': [describe_tensor(tensors[i]) for i in int_vector(graph, 2)],
        'operator_count': len(table_vector(graph, 3)),
    }


def main():
    data = (MODELS / 'blightscan_v3_demo_float32.tflite').read_bytes()
    meta = json.loads((MODELS / 'flutter_model_metadata.json').read_text())
    labels = (MODELS / 'labels.txt').read_text().splitlines()
    sha = hashlib.sha256(data).hexdigest()
    details = inspect_model(data)
    assert sha == EXPECTED_SHA
    assert labels == meta['classes'] == EXPECTED_LABELS
    assert meta['model_version'] == 'V3_internal_demo'
    assert details['input'] == [{'shape': [1, 224, 224, 3], 'type': 'float32'}]
    assert details['output'] == [{'shape': [1, 3], 'type': 'float32'}]
    assert meta['input_shape'] == [1, 224, 224, 3]
    assert meta['output_shape'] == [1, 3]
    assert meta['input_type'] == 'float32'
    assert '0..255' in meta['preprocessing'] and 'NO /255' in meta['preprocessing']
    print(json.dumps({'sha256': sha, 'bytes': len(data), 'labels': labels,
                      'preprocessing': meta['preprocessing'], **details}, indent=2))
    print('PASS: model identity and serialized contract; inference NOT RUN')


if __name__ == '__main__':
    main()
