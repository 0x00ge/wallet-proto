#!/bin/bash

# Resolve all input and output paths from the repository root, regardless of
# the directory from which this script is invoked.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$PROJECT_ROOT" || exit 1

function exit_if() {
    extcode=$1
    msg=$2
    if [ $extcode -ne 0 ]
    then
        if [ "msg$msg" != "msg" ]; then
            echo $msg >&2
        fi
        exit $extcode
    fi
}

echo $GOPATH

# 检查生成插件是否安装
if [ ! -f "$(go env GOPATH)/bin/protoc-gen-go" ] || [ ! -f "$(go env GOPATH)/bin/protoc-gen-go-grpc" ]
then
    echo 'Protocol Buffers plugin for Go is not installed.' >&2
    echo 'Please install it using:' >&2
    echo 'go install google.golang.org/protobuf/cmd/protoc-gen-go@latest' >&2
    echo 'go install google.golang.org/grpc/cmd/protoc-gen-go-grpc@latest' >&2
    exit 1
else
    echo Compiling go interfaces...
    export GO_PATH=$(go env GOPATH)
    export GOBIN=$GO_PATH/bin
    export PATH=$PATH:$GO_PATH/bin

    mkdir -p protobuf/pb/common protobuf/pb/walletgateway protobuf/pb/walletsign

    # 每个 proto 使用独立输出目录，避免不同 Go package 混在同一目录。
    protoc -I protobuf/proto --go_out=protobuf/pb/common --go_opt=paths=source_relative protobuf/proto/common.proto
    exit_if $? "Failed to generate common"

    protoc -I protobuf/proto --go_out=protobuf/pb/walletgateway --go_opt=paths=source_relative --go-grpc_out=protobuf/pb/walletgateway --go-grpc_opt=paths=source_relative,require_unimplemented_servers=false protobuf/proto/walletgateway.proto
    exit_if $? "Failed to generate walletgateway"

    protoc -I protobuf/proto --go_out=protobuf/pb/walletsign --go_opt=paths=source_relative --go-grpc_out=protobuf/pb/walletsign --go-grpc_opt=paths=source_relative,require_unimplemented_servers=false protobuf/proto/walletsign.proto
    exit_if $? "Failed to generate walletsign"

    echo Done
fi
